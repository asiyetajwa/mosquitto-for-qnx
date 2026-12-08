/*
 * rtexec: runs a command at a SCHED_FIFO priority. Identical code on QNX 8.0 and Linux, so the broker and the
 * benchmark client get the same real-time treatment on both systems.
 *
 *   rtexec PRIORITY command args...
 */
#include <errno.h>
#include <sched.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

int main(int argc, char **argv) {
    if (argc < 3) { fprintf(stderr, "usage: rtexec priority command args...\n"); return 2; }
    struct sched_param sp = { .sched_priority = atoi(argv[1]) };
    if (sched_setscheduler(0, SCHED_FIFO, &sp) != 0) { fprintf(stderr, "rtexec: SCHED_FIFO %s: %s\n", argv[1], strerror(errno)); return 1; }
    execvp(argv[2], argv + 2);
    fprintf(stderr, "rtexec: %s: %s\n", argv[2], strerror(errno));
    return 127;
}
