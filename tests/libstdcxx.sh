#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
sysroot=$(realpath "${1:?toolchain root required}")
dest=$(realpath "${2:?library root required}")
target=x86_64-lfs-linux-gnu
compiler=$sysroot/gcc-pass1/bin/$target-g++
headers=$dest/gcc-pass1/$target/include/c++/15.2.0
lib=$dest/usr/lib
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
for file in "$headers/vector" "$lib/libstdc++.so" "$lib/libstdc++.so.6" "$lib/libstdc++.a"; do
    [[ -s $file && $(realpath -e "$file") == "$dest/"* ]] || {
        echo "Missing or external target file: $file" >&2
        exit 1
    }
done
flags=()
if [[ $dest != "$sysroot" ]]; then
    flags=(-nostdinc++ -isystem "$headers" -isystem "$headers/$target" -L"$lib")
fi
"$compiler" "${flags[@]}" -std=c++17 -O2 -Wall -Werror \
    "$(dirname "$0")/libstdcxx.cc" -o "$tmp/probe"
"$sysroot/tools/bin/$target-readelf" -d "$tmp/probe" > "$tmp/dynamic"
grep -Fq 'Shared library: [libstdc++.so.6]' "$tmp/dynamic"
if grep -Eq 'RPATH|RUNPATH' "$tmp/dynamic"; then
    echo "Unexpected embedded library path" >&2
    exit 1
fi
loader=("$sysroot/lib64/ld-linux-x86-64.so.2" --inhibit-cache
        --library-path "$lib:$sysroot/usr/lib")
"${loader[@]}" --list "$tmp/probe" > "$tmp/loaded"
grep -Fq "libstdc++.so.6 => $lib/libstdc++.so.6 " "$tmp/loaded"
grep -Fq "libc.so.6 => $sysroot/usr/lib/libc.so.6 " "$tmp/loaded"
"${loader[@]}" "$tmp/probe"

# Pass-one libgcc lacks glibc's dynamic unwind support. Check static EH separately.
"$compiler" "${flags[@]}" -std=c++17 -O2 -Wall -Werror -static -DTEST_STATIC_UNWIND \
    "$(dirname "$0")/libstdcxx.cc" -o "$tmp/static"
"$tmp/static"
