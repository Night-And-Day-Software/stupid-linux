#!/usr/bin/env bash
set -e
stage=gcc-pass1
source "$(dirname "$0")/common.sh"
gnu=https://ftp.gnu.org/gnu
fetch "$gnu/gcc/gcc-15.2.0/gcc-15.2.0.tar.xz"
fetch "$gnu/gmp/gmp-6.3.0.tar.xz"
fetch "$gnu/mpfr/mpfr-4.2.2.tar.xz"
fetch "$gnu/mpc/mpc-1.3.1.tar.gz"
[[ ${1:-} != --verify-only ]] || exit 0

prefix=$sysroot/gcc-pass1
require_absent "$prefix"
bash tests/binutils.sh "$sysroot/tools"
tools=$sysroot/tools/bin/$target
[[ $("$tools-ld" --print-sysroot) == "$sysroot" ]]
extract gcc-15.2.0.tar.xz
extract gmp-6.3.0.tar.xz
extract mpfr-4.2.2.tar.xz
extract mpc-1.3.1.tar.gz
src=$work/gcc-15.2.0
mv "$work/gmp-6.3.0" "$src/gmp"
mv "$work/mpfr-4.2.2" "$src/mpfr"
mv "$work/mpc-1.3.1" "$src/mpc"
sed -i '/m64=/s/lib64/lib/' "$src/gcc/config/i386/t-linux64"

mkdir "$work/obj"
cd "$work/obj"
# Keep the temporary host compiler small. Target libraries use separate flags.
CFLAGS='-O0 -g0' CXXFLAGS='-O0 -g0' bash "$src/configure" \
    --prefix="$prefix" --target="$target" --with-sysroot="$sysroot" \
    --with-as="$tools-as" --with-ld="$tools-ld" \
    --with-glibc-version=2.42 --with-newlib --without-headers \
    --enable-default-pie --enable-default-ssp --enable-languages=c,c++ \
    --disable-nls --disable-shared --disable-multilib --disable-threads \
    --disable-libatomic --disable-libgomp --disable-libquadmath \
    --disable-libssp --disable-libvtv --disable-libstdcxx --disable-bootstrap
make -j"$jobs" all-gcc all-target-libgcc
make DESTDIR="$work/stage" install-gcc install-target-libgcc
staged=$work/stage$prefix
cat "$src"/gcc/{limitx,glimits,limity}.h > \
    "$staged/lib/gcc/$target/15.2.0/include/limits.h"
bash "$root/tests/gcc-pass1.sh" "$staged" "$sysroot"
mv -T "$staged" "$prefix"
