#!/usr/bin/env bash
# Runs the full upstream Mosquitto test suite on a QNX 8.0 target built with mkqnximage and booted under QEMU/KVM.
#   scripts/test-qnx.sh            (after scripts/build.sh qnx; needs: source ~/qnx800/qnxsdp-env.sh, KVM, qemu-system-x86)
# Results land in results/qnx/: suite.txt (one RESULT line per test), unit.txt, smoke.txt and core files of any crash.
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd); OUT=$HERE/out/qnx
cp "$HERE/target/mosquitto-target.sh" "$OUT/"
D=$(ls "$QNX_TARGET"/x86_64/usr/sbin/dumper "$QNX_TARGET"/x86_64/sbin/dumper 2>/dev/null | head -1 || true)
[ -n "$D" ] && cp "$D" "$OUT/bin/"   # QNX's dumper writes a core file for anything that crashes
"$HERE/target/mosquitto-suite-stage.sh" "$HERE" "$OUT"
# the suite writes far more than mkqnximage's default 64 MB data partition holds
MKQNX_EXTRA="--data-size=1024 --data-inodes=65536" GUEST_EXTRA=$OUT \
  "$HERE/target/qnx-guest.sh" "$OUT/bin" "sh /tmp/opt/mosquitto-target.sh" "$HERE/results/qnx" 2 3G
cat "$HERE/results/qnx/suite-summary.txt"
