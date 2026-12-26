#!/usr/bin/env bash
set -e
stage=gcc-pass2
source "$(dirname "$0")/common.sh"
gnu=https://ftp.gnu.org/gnu
fetch "$gnu/gcc/gcc-15.2.0/gcc-15.2.0.tar.xz"
fetch "$gnu/gmp/gmp-6.3.0.tar.xz"
fetch "$gnu/mpfr/mpfr-4.2.2.tar.xz"
fetch "$gnu/mpc/mpc-1.3.1.tar.gz"
[[ ${1:-} != --verify-only ]] || exit 0

prefix=$out/gcc-pass2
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
bash tests/libstdcxx.sh "$sysroot" "$sysroot"
sed -i '/thread_header =/s/@.*@/gthr-posix.h/' \
    "$src/libgcc/Makefile.in" "$src/libstdc++-v3/include/Makefile.in"
cd "$work/obj"
CFLAGS='-O0 -g0' CXXFLAGS='-O0 -g0' bash "$src/configure" \
    --build="$(sh "$src/config.guess")" --host="$target" --target="$target" \
    --prefix=/usr --with-build-sysroot="$sysroot" --enable-default-pie \
    --enable-default-ssp --disable-nls --disable-multilib --disable-libatomic \
    --disable-libgomp --disable-libquadmath --disable-libsanitizer --disable-libssp \
    --disable-libvtv --enable-languages=c,c++ --disable-bootstrap \
    LDFLAGS_FOR_TARGET="-L$PWD/$target/libgcc"
make -j"$jobs"
make DESTDIR="$work/stage" install
ln -s gcc "$work/stage/usr/bin/cc"
bash "$root/tests/gcc-pass2.sh" "$work/stage"
mv -T "$work/stage" "$prefix"
