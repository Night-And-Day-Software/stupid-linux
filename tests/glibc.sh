#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
sysroot=$(realpath "${1:?toolchain sysroot required}")
dest=$(realpath "${2:?target root required}")
target=x86_64-lfs-linux-gnu
cc=$sysroot/gcc-pass1/bin/$target-gcc
readelf=$sysroot/tools/bin/$target-readelf
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
interpreter=/lib64/ld-linux-x86-64.so.2
loader=$dest$interpreter
for required in "$loader" "$dest/usr/lib/libc.so.6" "$dest/usr/include/stdio.h"; do
    [[ -s $required ]] || { echo "Missing target file: $required" >&2; exit 1; }
done
[[ $(realpath -e "$loader") == "$dest/usr/lib/ld-linux-x86-64.so.2" ]]
[[ $(realpath -e "$dest/lib64/ld-lsb-x86-64.so.3") == "$dest/usr/lib/ld-linux-x86-64.so.2" ]]
flags=()
# On the installed tree exercise the compiler's default search paths.
if [[ $sysroot != "$dest" ]]; then
    flags+=(--sysroot="$dest")
fi
for file in Scrt1.o crti.o crtn.o libc.so; do
    path=$("$cc" "${flags[@]}" -print-file-name="$file")
    [[ $(realpath -e "$path") == "$dest/usr/lib/$file" ]] || {
        echo "Unexpected target file: $path" >&2
        exit 1
    }
done
"$cc" "${flags[@]}" -O2 -Wall -Werror -x c - -o "$tmp/probe" <<'C'
#include <gnu/libc-version.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <linux/version.h>
_Static_assert(LINUX_VERSION_CODE == KERNEL_VERSION(6,16,1), "unexpected UAPI");
int main(void) {
    char *version = strdup(gnu_get_libc_version());
    if (!version) return 1;
    int mismatch = strcmp(version, "2.42");
    printf("target glibc %s\n", version);
    free(version);
    return mismatch != 0;
}
C
"$readelf" -lWd "$tmp/probe" > "$tmp/elf"
grep -Fq "[Requesting program interpreter: $interpreter]" "$tmp/elf"
grep -Fq 'Shared library: [libc.so.6]' "$tmp/elf"
if grep -Eq 'RPATH|RUNPATH|/nix/store' "$tmp/elf"; then
    echo "Unexpected runtime path in probe" >&2
    exit 1
fi
run_loader=("$loader" --inhibit-cache --library-path "$dest/usr/lib")
"${run_loader[@]}" --list "$tmp/probe" > "$tmp/loaded"
grep -Fq "libc.so.6 => $dest/usr/lib/libc.so.6 " "$tmp/loaded"
"${run_loader[@]}" "$tmp/probe"
