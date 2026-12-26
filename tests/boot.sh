#!/usr/bin/env bash
set -euo pipefail
kernel=${KERNEL:?Set KERNEL to a test x86_64 bzImage}
tools=build/sysroot/tools/bin/x86_64-lfs-linux-gnu
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
root=$tmp/root
mkdir "$root"
case ${1:-binutils} in
    binutils)
        "$tools-as" --64 -o "$tmp/init.o" tests/init.S
        "$tools-ld" -o "$root/init" "$tmp/init.o"
        expected='stupid-linux: cross-linked init is PID 1'
        ;;
    userspace)
        cp -a build/userspace/. "$root/"
        install -m 755 tests/init-userspace.sh "$root/init"
        build/sysroot/gcc-pass1/bin/x86_64-lfs-linux-gnu-gcc \
            -O2 -Wall -Werror tests/init-glibc.c -o "$root/shutdown"
        expected="stupid-linux: Bash PID 1 and Coreutils pipeline passed"
        ;;
    glibc|libstdcxx)
        mkdir -p "$root/usr/lib"
        cp build/sysroot/usr/lib/{libc.so.6,ld-linux-x86-64.so.2} "$root/usr/lib/"
        cp -a build/sysroot/{lib,lib64} "$root/"
        if [[ $1 == libstdcxx ]]; then
            build/sysroot/gcc-pass1/bin/x86_64-lfs-linux-gnu-g++ \
                -std=c++17 -O2 -Wall -Werror tests/libstdcxx.cc -o "$root/init"
            cp -L build/sysroot/usr/lib/{libstdc++.so.6,libm.so.6} "$root/usr/lib/"
            expected='stupid-linux: C++ init is PID 1'
        else
            build/sysroot/gcc-pass1/bin/x86_64-lfs-linux-gnu-gcc \
                -O2 -Wall -Werror tests/init-glibc.c -o "$root/init"
            expected='stupid-linux: glibc 2.42 init is PID 1'
        fi
        ;;
    *) exit 2 ;;
esac
(cd "$root" && find . -mindepth 1 -print0 | cpio -0 --quiet -o -H newc --owner=0:0) \
    > "$tmp/init.cpio"
timeout 60 qemu-system-x86_64 -machine q35 -accel tcg -cpu max -m 512M \
    -display none -serial stdio -monitor none -nic none -no-reboot \
    -kernel "$kernel" -initrd "$tmp/init.cpio" \
    -append 'console=ttyS0 rdinit=/init panic=0' | tee "$tmp/serial"
grep -Fq "$expected" "$tmp/serial"
grep -q 'Power down' "$tmp/serial"
