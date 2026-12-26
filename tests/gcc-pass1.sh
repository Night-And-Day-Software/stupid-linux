#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
prefix=$(realpath "${1:?compiler prefix required}")
sysroot=$(realpath "${2:?sysroot required}")
target=x86_64-lfs-linux-gnu
cc=$prefix/bin/$target-gcc
tools=$sysroot/tools/bin/$target
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

[[ $("$cc" -dumpmachine) == "$target" ]]
[[ $("$cc" -dumpfullversion) == 15.2.0 ]]
[[ $("$cc" -print-sysroot) == "$sysroot" ]]
[[ $("$cc" -print-prog-name=as) == "$tools-as" ]]
[[ $("$cc" -print-prog-name=ld) == "$tools-ld" ]]
libgcc=$("$cc" -print-libgcc-file-name)
[[ $libgcc == "$prefix/"* && -s $libgcc ]]
# Exercise C++, C linkage and a 128-bit division helper supplied by libgcc.
"$prefix/bin/$target-g++" -ffreestanding -c -x c++ -o "$tmp/math.o" - <<'CPP'
extern "C" int quotient(__int128 n, __int128 d) { return n / d; }
CPP
"$cc" -ffreestanding -nostdlib -static -x c - -x none "$tmp/math.o" \
    -lgcc -o "$tmp/probe" <<'C'
extern int quotient(__int128, __int128);
void _start(void) {
    int result = quotient(126, 3);
    __asm__ volatile ("syscall" : : "a"(60), "D"(result) : "rcx", "r11", "memory");
    __builtin_unreachable();
}
C
status=0
"$tmp/probe" || status=$?
[[ $status == 42 ]] || { echo "Unexpected probe status $status" >&2; exit 1; }
echo "GCC pass one compiled and linked C, C++ and static libgcc"
