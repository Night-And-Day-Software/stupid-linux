#!/usr/bin/env bash
set -e
stage=userspace
source "$(dirname "$0")/common.sh"
gnu=https://ftp.gnu.org/gnu
fetch "$gnu/bash/bash-5.3.tar.gz"
fetch "$gnu/coreutils/coreutils-9.7.tar.xz"
fetch "$gnu/ncurses/ncurses-6.5.tar.gz"
[[ ${1:-} != --verify-only ]] || exit 0
require_absent "$out/userspace"
bash tests/glibc.sh "$sysroot" "$sysroot"
dest=$work/root
mkdir -p "$dest/usr/"{bin,sbin,lib}
ln -s usr/bin "$dest/bin"
ln -s usr/lib "$dest/lib"
cp -a "$sysroot/lib64" "$dest/"
cp "$sysroot/usr/lib/"{ld-linux-x86-64.so.2,libc.so.6,libm.so.6} "$dest/usr/lib/"
unset TERMINFO TERMINFO_DIRS
command -v tic >/dev/null || { echo "Host tic required" >&2; exit 1; }
export CFLAGS='-O1 -g0'
build_coreutils() (
    extract coreutils-9.7.tar.xz
    cd "$work/coreutils-9.7"
    bash configure --prefix=/usr --build="$(sh build-aux/config.guess)" --host="$target" \
        --enable-install-program=hostname --enable-no-install-program=kill,uptime \
        --disable-nls
    make -j"$1"
    make DESTDIR="$work/core" install
    mkdir -p "$work/core/usr/sbin"
    mv "$work/core/usr/bin/chroot" "$work/core/usr/sbin/"
)
build_shell() (
    extract ncurses-6.5.tar.gz
    cd "$work/ncurses-6.5"
    bash configure --prefix=/usr --host="$target" --build="$(sh config.guess)" \
        --with-shared --without-normal --without-debug --without-ada --without-cxx \
        --disable-stripping --enable-widec --without-manpages --without-tests \
        --with-terminfo-dirs=/usr/share/terminfo AWK=gawk
    make -j"$1"
    make DESTDIR="$dest" install
    ln -s libncursesw.so "$dest/usr/lib/libncurses.so"
    extract bash-5.3.tar.gz
    cd "$work/bash-5.3"
    # Target glibc implements getcwd(NULL, 0). The cross probe defaults to no.
    bash_cv_getcwd_malloc=yes \
    CPPFLAGS="-I$dest/usr/include" LDFLAGS="-L$dest/usr/lib" \
        bash configure --prefix=/usr --build="$(sh support/config.guess)" \
        --host="$target" --without-bash-malloc --disable-nls
    make -j"$1"
    make DESTDIR="$dest" install
    ln -s bash "$dest/usr/bin/sh"
)
if (( jobs > 1 )); then
    build_coreutils "$((jobs / 2))" > "$work/core.log" 2>&1 &
    core=$!
    build_shell "$(((jobs + 1) / 2))" > "$work/shell.log" 2>&1 &
    shell=$!
    result=0
    wait "$core" || result=1
    wait "$shell" || result=1
    if (( result )); then
        tail -n 20 "$work/"*.log >&2
        exit 1
    fi
else
    build_coreutils 1
    build_shell 1
fi
cp -a "$work/core/usr/." "$dest/usr/"
bash "$root/tests/userspace.sh" "$dest"
mv -T "$dest" "$out/userspace"
