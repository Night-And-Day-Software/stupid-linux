#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
tools=${1:?expected tools prefix}/bin/x86_64-lfs-linux-gnu
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

# Direct Linux exit syscall tests both cross tools before GCC or libc exists.
"$tools-as" --64 -o "$tmp/exit.o" <<'ASM'
.global _start
_start:
    mov $60, %eax
    mov $42, %edi
    syscall
ASM
"$tools-ld" -o "$tmp/exit" "$tmp/exit.o"
"$tools-readelf" -h "$tmp/exit" > "$tmp/header"
grep -Eq 'Machine: +Advanced Micro Devices X86-64' "$tmp/header"
status=0
"$tmp/exit" || status=$?
[[ $status == 42 ]] || { echo "Unexpected exit status $status" >&2; exit 1; }
echo "Cross-assembled and linked x86_64 executable returned 42"
