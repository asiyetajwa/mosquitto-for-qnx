#!/usr/bin/env bash
# Boots a minimal Linux guest (the runner's own Ubuntu kernel, a busybox initramfs) under QEMU/KVM with the same
# vCPU count and memory as the QNX guest, runs a project's harness inside it, and copies the results out of the
# serial console. Usage: linux-guest.sh BIN_DIR HARNESS_CMD OUT_DIR [SMP] [MEM]
#   HARNESS_CMD runs inside the guest with the binaries at /opt/bin and must write its results to /out.
set -euo pipefail
BIN=$1; CMD=$2; OUT=$3; SMP=${4:-2}; MEM=${5:-1G}
W=$(mktemp -d); R=$W/root
mkdir -p $R/{bin,sbin,proc,sys,dev,run,tmp,out,opt/bin,etc}
cp /usr/bin/busybox $R/bin/busybox
for a in $($R/bin/busybox --list); do [ "$a" = busybox ] || ln -sf busybox $R/bin/$a; done
cp -r "$BIN"/. $R/opt/bin/
[ -d "${GUEST_EXTRA:-/nonexistent}" ] && cp -r "$GUEST_EXTRA"/. $R/opt/
# dynamically linked programs bring their shared libraries (and the loader) at the same paths as on the runner
find $R/opt -type f -perm -u+x | while read -r f; do
  file "$f" | grep -q 'dynamically linked' || continue
  LD_LIBRARY_PATH="$R/opt/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" ldd "$f" 2>/dev/null | grep -oE '/[^ ]+' || true
done | sort -u | { grep -v "^$R" || true; } | while read -r l; do [ -e "$l" ] && cp -L --parents "$l" $R/ 2>/dev/null || true; done
# glibc loads libgcc_s at run time for pthread_cancel, so ldd does not list it
if [ -d $R/lib64 ]; then cp -L --parents /lib/x86_64-linux-gnu/libgcc_s.so.1 $R/ 2>/dev/null || true; fi
printf "root:x:0:0:root:/root:/bin/sh\n" > $R/etc/passwd; printf "root:x:0:\n" > $R/etc/group
cat > $R/init <<INIT
#!/bin/sh
mount -t proc proc /proc; mount -t sysfs sys /sys; mount -t devtmpfs dev /dev
mkdir -p /dev/shm; mount -t tmpfs tmpfs /dev/shm; mount -t tmpfs tmpfs /run; mount -t tmpfs tmpfs /tmp
ip link set lo up
echo "guest: \$(uname -r), \$(nproc) cpus, preempt: \$(cat /sys/kernel/debug/sched/preempt 2>/dev/null || uname -v)"
cd /opt; export PATH=/opt/bin:\$PATH
$CMD
echo "=====RESULTS-BEGIN====="; tar -C /out -cf - . | base64; echo "=====RESULTS-END====="
poweroff -f
INIT
chmod +x $R/init
(cd $R && find . | cpio -o -H newc --quiet | gzip -1) > $W/initrd.gz
KERNEL=/boot/vmlinuz-$(uname -r); sudo cp "$KERNEL" $W/vmlinuz; sudo chmod 644 $W/vmlinuz
timeout ${GUEST_TIMEOUT:-1200} ${QEMU_PIN:+taskset -c $QEMU_PIN} qemu-system-x86_64 -machine q35,accel=kvm -cpu host -smp "$SMP" -m "$MEM" ${QEMU_EXTRA:-} -kernel $W/vmlinuz -initrd $W/initrd.gz \
  -append "console=ttyS0 quiet panic=-1" -nographic -no-reboot -serial mon:stdio > $W/console.log 2>&1 || true
grep -v -e "^[A-Za-z0-9+/=]*$" $W/console.log | tail -80 || true
mkdir -p "$OUT"
sed -n '/=====RESULTS-BEGIN=====/,/=====RESULTS-END=====/p' $W/console.log | sed '1d;$d' | tr -d '\r' | base64 -d | tar -C "$OUT" -xf -
ls -l "$OUT"
