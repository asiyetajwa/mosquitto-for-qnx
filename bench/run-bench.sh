#!/bin/sh
# Runs the Mosquitto benchmark on the target, identically on QNX 8.0 and Linux, and writes one JSON line per case.
#   bench/run-bench.sh ROOT OUT_FILE
# ROOT holds the installed build (bin/, sbin/, lib/). Every case starts a fresh broker on 127.0.0.1:1883.
#   idle cases:      broker and client at the default priority, nothing else running
#   neighbour cases: spin keeps every CPU busy (2 threads per CPU at the default priority) while the broker and the
#                    client run at SCHED_FIFO 20 through rtexec: the mixed-criticality setup, the same on both systems
#   neighbour_default: the same load with the broker and client left at the default priority (for reference)
R=$1; OUT=$2
SYS=$(uname -s); NCPU=$(getconf _NPROCESSORS_ONLN 2>/dev/null || nproc 2>/dev/null || echo 2)
export LD_LIBRARY_PATH="$R/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
B=$R/bin; CONF=/tmp/mqbench.conf; LAT_N=${LAT_N:-20000}; LAT_I=${LAT_I:-500}
# no queue limit: a throughput run must count what the broker delivers, not what its default 1000-message queue drops
printf 'listener 1883 127.0.0.1\nlistener 0 /tmp/mqbench.sock\nallow_anonymous true\nuser root\nmax_queued_messages 0\n' > $CONF
: > "$OUT"

broker() { # [rtexec prio]
  "$@" "$R/sbin/mosquitto" -c $CONF > /tmp/mqbench-broker.log 2>&1 & BROKER=$!
  sleep 1
}
stop_case() { kill $BROKER $SPIN 2>/dev/null; wait $BROKER 2>/dev/null; BROKER=; SPIN=; sleep 1; }
case_() { # name rt(0|1) neighbour(0|1) mqbench args...
  name=$1; rt=$2; nb=$3; shift 3
  pre=""; [ "$rt" = 1 ] && pre="$B/rtexec 20"
  broker $pre
  if [ "$nb" = 1 ]; then "$B/spin" $((NCPU * 2)) 600 & SPIN=$!; sleep 1; fi
  # on QNX, QNX's hogs samples CPU per process once a second while each throughput case runs
  if [ "$SYS" = QNX ] && command -v hogs >/dev/null 2>&1 && [ "$1" = thr ]; then hogs -s 1 -i 4 > "$OUT.$name.hogs" 2>&1 & fi
  line=$($pre "$B/mqbench" "$@" 2>>/tmp/mqbench.err)
  echo "{\"system\":\"$SYS\",\"cpus\":$NCPU,\"case\":\"$name\",\"result\":${line:-null}}" >> "$OUT"
  echo "$name: $line"
  stop_case
}

echo "bench: $SYS, $NCPU cpus"
case_ lat_idle          0 0 lat -n $LAT_N -i $LAT_I -s 64 -q 0
case_ lat_neighbour     1 1 lat -n $LAT_N -i $LAT_I -s 64 -q 0
case_ lat_neighbour_default 0 1 lat -n $LAT_N -i $LAT_I -s 64 -q 0
case_ thr_qos0_idle     0 0 thr -n 200000 -s 64 -q 0
case_ thr_qos1_idle     0 0 thr -n 50000 -s 64 -q 1
case_ thr_qos0_neighbour 1 1 thr -n 200000 -s 64 -q 0
# the same over a Unix-domain socket (port 0), to separate the TCP/IP loopback path from the broker itself
case_ lat_idle_unix     0 0 lat -h /tmp/mqbench.sock -p 0 -n $LAT_N -i $LAT_I -s 64 -q 0
case_ thr_qos0_idle_unix 0 0 thr -h /tmp/mqbench.sock -p 0 -n 200000 -s 64 -q 0
cat /tmp/mqbench.err 2>/dev/null | tail -5
