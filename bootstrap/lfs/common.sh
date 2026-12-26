# Sourced by each LFS stage. Callers supply a fixed stage name.
set -euo pipefail
export LC_ALL=C
umask 022
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
root=$(pwd -P)
target=x86_64-lfs-linux-gnu
out=$root/build
sysroot=$out/sysroot
jobs=${JOBS:-2}
[[ $EUID != 0 && $(uname -sm) == "Linux x86_64" ]] || {
    echo "Use an unprivileged x86_64 Linux account" >&2
    exit 1
}
[[ $jobs =~ ^[1-9][0-9]*$ && $root != *[[:space:]]* ]] || exit 2
for path in "$out" "$out/sources" "$sysroot"; do
    [[ ! -L $path ]] || exit 1
    mkdir -p "$path"
done
exec 9>"$out/bootstrap.lock"
case $stage in
    gcc-pass2|binutils-pass2|utilities|gettext|bison|perl|python|texinfo|util-linux)
        # These stages read the sysroot and publish to disjoint output trees.
        flock -sn 9 || exit 1
        exec 8>"$out/$stage.lock"
        flock -n 8 || exit 1
        ;;
    *)
        flock -n 9 || { echo "Another bootstrap is running" >&2; exit 1; }
        ;;
esac
work=$(mktemp -d "$out/$stage.XXXXXXXX")
cleanup_stage() {
    if [[ $? != 0 && ${KEEP_FAILED:-0} == 1 ]]; then
        echo "Retained failed build at $work" >&2
    else
        rm -rf -- "$work"
    fi
}
trap cleanup_stage EXIT
export PATH="$sysroot/gcc-pass1/bin:$sysroot/tools/bin:$PATH"
unset CPATH LIBRARY_PATH C_INCLUDE_PATH CPLUS_INCLUDE_PATH GCC_EXEC_PREFIX COMPILER_PATH

# Only the named entry is checked, so each stage can be fetched independently.
verify_file() {
    local directory=$1 name=$2
    (cd "$directory" && awk -v file="$name" '$2 == file' \
        "$root/bootstrap/lfs/SHA512SUMS" | sha512sum -c -)
}

fetch() {
    local url=$1 name=${1##*/}
    if [[ ! -f $out/sources/$name ]]; then
        curl --fail --location --proto '=https' --retry 3 "$url" -o "$work/$name"
        verify_file "$work" "$name"
        mv -T "$work/$name" "$out/sources/$name"
    fi
    verify_file "$out/sources" "$name"
}

extract() {
    python3 - "$out/sources/$1" "$work" <<'PY'
import sys
import tarfile

with tarfile.open(sys.argv[1], 'r:*') as archive:
    archive.extractall(sys.argv[2], filter='data')
PY
}

require_absent() {
    if [[ -e $1 || -L $1 ]]; then
        echo "Refusing to overwrite $1. Use make test or move build/ aside." >&2
        exit 1
    fi
}
