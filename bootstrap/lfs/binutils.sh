#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
umask 022
cd "$(dirname "$0")/../.."
root=$(pwd -P)
target=x86_64-lfs-linux-gnu
archive=binutils-2.45.tar.xz
out=$root/build
jobs=${JOBS:-2}
[[ $EUID != 0 && $(uname -sm) == "Linux x86_64" ]] || {
    echo "Use an unprivileged x86_64 Linux account" >&2
    exit 1
}
[[ $jobs =~ ^[1-9][0-9]*$ && $root != *[[:space:]]* ]] || exit 2
for path in "$out" "$out/sources" "$out/sysroot"; do
    [[ ! -L $path ]] || exit 1
    mkdir -p "$path"
done
exec 9>"$out/bootstrap.lock"
flock -n 9 || { echo "Another bootstrap is running" >&2; exit 1; }
work=$(mktemp -d "$out/binutils.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
source_file=$out/sources/$archive
if [[ ! -f $source_file ]]; then
    curl --fail --location --proto '=https' --retry 3 \
        "https://ftp.gnu.org/gnu/binutils/$archive" -o "$work/$archive"
    (cd "$work" && sha512sum -c "$root/bootstrap/lfs/SHA512SUMS")
    mv -T "$work/$archive" "$source_file"
fi
(cd "$out/sources" && sha512sum -c "$root/bootstrap/lfs/SHA512SUMS")
[[ ${1:-} != --verify-only ]] || exit 0
prefix=$out/sysroot/tools
if [[ -e $prefix || -L $prefix ]]; then
    echo "Refusing to overwrite $prefix. Use make test or move build/ aside." >&2
    exit 1
fi
python3 - "$source_file" "$work" <<'PY'
import sys, tarfile
with tarfile.open(sys.argv[1], 'r:xz') as archive:
    archive.extractall(sys.argv[2], filter='data')
PY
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
