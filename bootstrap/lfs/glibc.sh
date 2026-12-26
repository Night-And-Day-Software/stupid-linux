#!/usr/bin/env bash
set -e
stage=glibc
source "$(dirname "$0")/common.sh"
fetch https://ftp.gnu.org/gnu/glibc/glibc-2.42.tar.xz
fetch https://www.linuxfromscratch.org/patches/lfs/12.4/glibc-2.42-fhs-1.patch
[[ ${1:-} != --verify-only ]] || exit 0

bash tests/gcc-pass1.sh "$sysroot/gcc-pass1" "$sysroot"
bash tests/linux-headers.sh "$sysroot" "$sysroot/linux-headers"
for entry in usr lib lib64 bin sbin etc var; do
    require_absent "$sysroot/$entry"
done
dest=$work/root
mkdir -p "$dest/usr/"{bin,lib,sbin} "$dest/lib64" "$work/obj"
cp -a "$sysroot/linux-headers" "$dest/usr/include"
for entry in lib bin sbin; do
    ln -s "usr/$entry" "$dest/$entry"
done
for loader in ld-linux-x86-64.so.2 ld-lsb-x86-64.so.3; do
    ln -s ../lib/ld-linux-x86-64.so.2 "$dest/lib64/$loader"
done

extract glibc-2.42.tar.xz
src=$work/glibc-2.42
patch -d "$src" -Np1 -i "$out/sources/glibc-2.42-fhs-1.patch"
cd "$work/obj"
echo 'rootsbindir=/usr/sbin' > configparms
CC="$target-gcc" CXX="$target-g++" bash "$src/configure" \
    --prefix=/usr --host="$target" --build="$(bash "$src/scripts/config.guess")" \
    --with-headers="$dest/usr/include" --disable-nscd --enable-kernel=5.4 \
    libc_cv_slibdir=/usr/lib
make -j"$jobs"
make DESTDIR="$dest" install
sed -i '/RTLDLIST=/s@/usr@@g' "$dest/usr/bin/ldd"
bash "$root/tests/glibc.sh" "$sysroot" "$dest"

# Check every destination before publishing anything. Keep host tools separate.
for path in "$dest"/*; do
    require_absent "$sysroot/${path##*/}"
done
for path in "$dest"/*; do
    mv -T "$path" "$sysroot/${path##*/}"
done
