#!/usr/bin/env bash
# Runs bench/run-bench.sh in a QNX 8.0 guest and a Linux guest with the same vCPUs, memory and QEMU options.
#   scripts/bench.sh               (after scripts/build.sh linux and qnx; needs the SDP environment, KVM, busybox-static, cpio)
# Writes results/bench/qnx-bench.jsonl and linux-bench.jsonl, one JSON line per case.
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd); R=$HERE/results/bench; SMP=${SMP:-2}; MEM=${MEM:-1G}
export QEMU_EXTRA=${QEMU_EXTRA:--overcommit cpu-pm=on}   # both guests keep an idle vCPU's HLT inside the guest
for t in linux qnx; do cp "$HERE/bench/run-bench.sh" "$HERE/out/$t/"; rm -rf "$HERE/out/$t/tests"; done   # the guests need only the broker and the benchmark
cp "$QNX_TARGET/x86_64/usr/bin/hogs" "$HERE/out/qnx/bin/"   # QNX's per-process CPU sampler
GUEST_EXTRA=$HERE/out/qnx "$HERE/target/qnx-guest.sh" "$HERE/out/qnx/bin" "sh /tmp/opt/run-bench.sh /tmp/opt /tmp/out/qnx-bench.jsonl" "$R" $SMP $MEM
GUEST_EXTRA=$HERE/out/linux "$HERE/target/linux-guest.sh" "$HERE/out/linux/bin" "sh /opt/run-bench.sh /opt /out/linux-bench.jsonl" "$R" $SMP $MEM
cat "$R"/*.jsonl
