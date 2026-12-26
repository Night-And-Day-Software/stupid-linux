#!/usr/bin/env bash
set -euo pipefail
sysroot=${1:?sysroot required}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/usr/lib"
cp -a "$sysroot/lib" "$sysroot/lib64" "$tmp/"
cp "$sysroot/usr/lib/ld-linux-x86-64.so.2" "$tmp/usr/lib/"
if bash tests/glibc.sh "$sysroot" "$tmp" > "$tmp/log" 2>&1; then
    echo "Accepted sysroot missing libc" >&2
    exit 1
fi
grep -Fq "Missing target file: $tmp/usr/lib/libc.so.6" "$tmp/log"
echo "Rejected sysroot missing target libc"
