#!/usr/bin/env bash
set -e
stage=libstdcxx
source "$(dirname "$0")/common.sh"
fetch https://ftp.gnu.org/gnu/gcc/gcc-15.2.0/gcc-15.2.0.tar.xz
bash tests/glibc.sh "$sysroot" "$sysroot"
headers=gcc-pass1/$target/include/c++/15.2.0
require_absent "$sysroot/$headers"
require_absent "$sysroot/usr/lib/libstdc++.so"
extract gcc-15.2.0.tar.xz
src=$work/gcc-15.2.0
mkdir "$work/obj"
cd "$work/obj"
bash "$src/libstdc++-v3/configure" --host="$target" \
    --build="$(bash "$src/config.guess")" --prefix=/usr --libdir=/usr/lib \
    --disable-multilib --disable-nls --disable-libstdcxx-pch \
    --with-gxx-include-dir="/$headers"
make -j"$jobs"
dest=$work/stage
make DESTDIR="$dest" install
find "$dest/usr/lib" -name '*.la' -delete
bash "$root/tests/libstdcxx.sh" "$sysroot" "$dest"
for path in "$dest/usr/lib/"*; do
    require_absent "$sysroot/usr/lib/${path##*/}"
done
mkdir -p "$sysroot/${headers%/*}"
for path in "$dest/usr/lib/"*; do
    mv -T "$path" "$sysroot/usr/lib/${path##*/}"
done
mv -T "$dest/$headers" "$sysroot/$headers"
