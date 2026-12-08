/*
 * spin: the CPU-saturating neighbour. Starts THREADS threads that spin on the CPU at the default priority for
 * SECONDS, then exits. Identical code on QNX 8.0 and Linux.
 *
 *   spin THREADS SECONDS
 */
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>

static volatile int stop;
static void *run(void *a) { (void)a; volatile uint64_t x = 0; while (!stop) for (int i = 0; i < 100000; i++) x += (uint64_t)i * 2654435761u; return NULL; }

int main(int argc, char **argv) {
    if (argc < 3) { fprintf(stderr, "usage: spin threads seconds\n"); return 2; }
    int n = atoi(argv[1]); if (n < 1) n = 1; if (n > 256) n = 256;
    pthread_t t[256];
    for (int i = 0; i < n; i++) pthread_create(&t[i], NULL, run, NULL);
    sleep((unsigned)atoi(argv[2]));
    stop = 1;
    for (int i = 0; i < n; i++) pthread_join(t[i], NULL);
    return 0;
}
