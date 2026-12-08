/*
 * mqbench: round-trip latency and throughput through a Mosquitto broker, measured with upstream libmosquitto.
 * Identical code on QNX 8.0 and Linux. One JSON line per run on stdout.
 *
 *   mqbench lat  [-h host] [-p port] [-n messages] [-s payload_bytes] [-q qos] [-i interval_us]
 *       one client publishes to bench/ping with a timestamp; the same client is subscribed and records the time
 *       from publish to delivery for every message: p50, p99, p99.9 and max in microseconds.
 *   mqbench thr  [-h host] [-p port] [-n messages] [-s payload_bytes] [-q qos]
 *       one publisher sends n messages as fast as the broker accepts them, one subscriber counts them:
 *       messages per second delivered, and how many arrived.
 */
#define _GNU_SOURCE
#include <mosquitto.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

static uint64_t now_ns(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (uint64_t)t.tv_sec * 1000000000ull + (uint64_t)t.tv_nsec; }
static int cmp_u64(const void *a, const void *b) { uint64_t x = *(const uint64_t *)a, y = *(const uint64_t *)b; return x < y ? -1 : x > y; }

static uint64_t *lat; static volatile long got; static long want; static int subscribed;
static void on_subscribe(struct mosquitto *m, void *u, int mid, int n, const int *q) { (void)m; (void)u; (void)mid; (void)n; (void)q; subscribed = 1; }
static void on_message_lat(struct mosquitto *m, void *u, const struct mosquitto_message *msg) {
    (void)m; (void)u;
    uint64_t t = now_ns(), sent; long idx;
    if (msg->payloadlen < (int)(sizeof sent + sizeof idx)) return;
    memcpy(&sent, msg->payload, sizeof sent); memcpy(&idx, (char *)msg->payload + sizeof sent, sizeof idx);
    if (idx >= 0 && idx < want) lat[idx] = t - sent;
    got++;
}
static void on_message_thr(struct mosquitto *m, void *u, const struct mosquitto_message *msg) { (void)m; (void)u; (void)msg; got++; }

static struct mosquitto *client(const char *id, const char *host, int port) {
    struct mosquitto *m = mosquitto_new(id, true, NULL);
    if (!m || mosquitto_connect(m, host, port, 30) != MOSQ_ERR_SUCCESS) { fprintf(stderr, "mqbench: cannot connect to %s:%d\n", host, port); exit(1); }
    return m;
}

int main(int argc, char **argv) {
    if (argc < 2) { fprintf(stderr, "usage: mqbench lat|thr [-h host] [-p port] [-n n] [-s bytes] [-q qos] [-i us]\n"); return 2; }
    const char *mode = argv[1], *host = "127.0.0.1"; int port = 1883, size = 64, qos = 0, opt; long interval = 1000; want = 10000;
    optind = 2;
    while ((opt = getopt(argc, argv, "h:p:n:s:q:i:")) != -1) {
        if (opt == 'h') host = optarg; else if (opt == 'p') port = atoi(optarg); else if (opt == 'n') want = atol(optarg);
        else if (opt == 's') size = atoi(optarg); else if (opt == 'q') qos = atoi(optarg); else if (opt == 'i') interval = atol(optarg);
    }
    if (size < 16) size = 16;
    mosquitto_lib_init();
    char *buf = calloc(1, (size_t)size);
    if (!strcmp(mode, "lat")) {
        lat = calloc((size_t)want, sizeof *lat);
        struct mosquitto *m = client("mqbench-lat", host, port);
        mosquitto_subscribe_callback_set(m, on_subscribe);
        mosquitto_message_callback_set(m, on_message_lat);
        mosquitto_subscribe(m, NULL, "bench/ping", qos);
        while (!subscribed) mosquitto_loop(m, 100, 1);
        for (long i = 0; i < want; i++) {
            uint64_t t = now_ns();
            memcpy(buf, &t, sizeof t); memcpy(buf + sizeof t, &i, sizeof i);
            mosquitto_publish(m, NULL, "bench/ping", size, buf, qos, false);
            uint64_t until = t + (uint64_t)interval * 1000;
            while (now_ns() < until || got <= i) { if (mosquitto_loop(m, 1, 1) != MOSQ_ERR_SUCCESS) break; if (now_ns() > t + 2000000000ull) break; }
        }
        long n = 0;
        for (long i = 0; i < want; i++) if (lat[i]) lat[n++] = lat[i];
        qsort(lat, (size_t)n, sizeof *lat, cmp_u64);
        #define P(q) (n ? lat[(long)((n - 1) * (q))] / 1e3 : 0)
        printf("{\"mode\":\"lat\",\"messages\":%ld,\"delivered\":%ld,\"payload\":%d,\"qos\":%d,\"interval_us\":%ld,"
               "\"p50_us\":%.1f,\"p99_us\":%.1f,\"p999_us\":%.1f,\"max_us\":%.1f}\n",
               want, n, size, qos, interval, P(0.5), P(0.99), P(0.999), n ? lat[n - 1] / 1e3 : 0);
    } else if (!strcmp(mode, "thr")) {
        struct mosquitto *s = client("mqbench-sub", host, port), *p = client("mqbench-pub", host, port);
        mosquitto_subscribe_callback_set(s, on_subscribe);
        mosquitto_message_callback_set(s, on_message_thr);
        mosquitto_subscribe(s, NULL, "bench/thr", qos);
        while (!subscribed) mosquitto_loop(s, 100, 1);
        mosquitto_loop_start(s);
        uint64_t t0 = now_ns();
        for (long i = 0; i < want; i++) {
            while (mosquitto_publish(p, NULL, "bench/thr", size, buf, qos, false) == MOSQ_ERR_NOMEM) mosquitto_loop(p, 1, 1);
            if ((i & 63) == 0) mosquitto_loop(p, 0, 1);
        }
        while (mosquitto_want_write(p)) mosquitto_loop(p, 10, 1);
        uint64_t deadline = now_ns() + 10000000000ull;
        long last = -1; uint64_t still = now_ns();
        while (got < want && now_ns() < deadline) {
            mosquitto_loop(p, 10, 1);
            if (got != last) { last = got; still = now_ns(); } else if (now_ns() - still > 1000000000ull) break;
        }
        double secs = (still - t0) / 1e9;
        mosquitto_loop_stop(s, true);
        printf("{\"mode\":\"thr\",\"messages\":%ld,\"delivered\":%ld,\"payload\":%d,\"qos\":%d,\"seconds\":%.3f,\"msgs_per_s\":%.0f}\n",
               want, (long)got, size, qos, secs, got / secs);
    } else { fprintf(stderr, "mqbench: unknown mode %s\n", mode); return 2; }
    mosquitto_lib_cleanup();
    return 0;
}
