#!/usr/bin/env bash
set -e
stage=binutils
source "$(dirname "$0")/common.sh"
archive=binutils-2.45.tar.xz
fetch "https://ftp.gnu.org/gnu/binutils/$archive"
[[ ${1:-} != --verify-only ]] || exit 0
prefix=$sysroot/tools
require_absent "$prefix"
extract "$archive"
mkdir "$work/obj"
cd "$work/obj"
bash ../binutils-2.45/configure --prefix="$prefix" \
    --with-sysroot="$out/sysroot" --target="$target" \
    --disable-nls --enable-gprofng=no --disable-werror \
    --enable-new-dtags --enable-default-hash-style=gnu
make -j"$jobs"
make DESTDIR="$work/stage" install
bash "$root/tests/binutils.sh" "$work/stage$prefix"
mv -T "$work/stage$prefix" "$prefix"
