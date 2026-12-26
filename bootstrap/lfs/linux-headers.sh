#!/usr/bin/env bash
set -e
stage=linux-headers
source "$(dirname "$0")/common.sh"
fetch https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-6.16.1.tar.xz
[[ ${1:-} != --verify-only ]] || exit 0

prefix=$sysroot/linux-headers
require_absent "$prefix"
bash tests/gcc-pass1.sh "$sysroot/gcc-pass1" "$sysroot"
extract linux-6.16.1.tar.xz
cd "$work/linux-6.16.1"
make ARCH=x86_64 -j"$jobs" headers
find usr/include -type f ! -name '*.h' -delete
bash "$root/tests/linux-headers.sh" "$sysroot" "$PWD/usr/include"
mv -T usr/include "$prefix"
