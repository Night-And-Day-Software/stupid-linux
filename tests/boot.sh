#!/usr/bin/env bash
set -euo pipefail
kernel=${KERNEL:?Set KERNEL to a test x86_64 bzImage}
tools=build/sysroot/tools/bin/x86_64-lfs-linux-gnu
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
"$tools-as" --64 -o "$tmp/init.o" tests/init.S
"$tools-ld" -o "$tmp/init" "$tmp/init.o"
(cd "$tmp" && printf 'init\n' | cpio --quiet -o -H newc --owner=0:0 > init.cpio)
timeout 60 qemu-system-x86_64 -machine q35 -accel tcg -cpu max -m 512M \
    -display none -serial stdio -monitor none -nic none -no-reboot \
    -kernel "$kernel" -initrd "$tmp/init.cpio" \
    -append 'console=ttyS0 rdinit=/init panic=0' | tee "$tmp/serial"
grep -q '^stupid-linux: cross-linked init is PID 1' "$tmp/serial"
grep -q 'Power down' "$tmp/serial"
