#!/usr/bin/env bash
set -e
stage=binutils-pass2
source "$(dirname "$0")/common.sh"
require_absent "$out/$stage"
fetch https://ftp.gnu.org/gnu/binutils/binutils-2.45.tar.xz
bash tests/glibc.sh "$sysroot" "$sysroot"
extract binutils-2.45.tar.xz
src=$work/binutils-2.45
sed -i '6031s/$add_dir//' "$src/ltmain.sh"
mkdir "$work/obj"
cd "$work/obj"
CFLAGS='-O1 -g0' CXXFLAGS='-O1 -g0' bash "$src/configure" \
    --prefix=/usr --build="$(sh "$src/config.guess")" --host="$target" \
    --disable-nls --enable-shared --enable-gprofng=no --disable-werror \
    --enable-64-bit-bfd --enable-new-dtags --enable-default-hash-style=gnu
make -j"$jobs"
make DESTDIR="$work/stage" install
rm -f "$work/stage/usr/lib/"lib{bfd,ctf,ctf-nobfd,opcodes,sframe}.{a,la}
bash "$root/tests/binutils-pass2.sh" "$work/stage"
mv -T "$work/stage" "$out/$stage"
