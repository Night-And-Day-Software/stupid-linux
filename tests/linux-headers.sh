#!/usr/bin/env bash
set -euo pipefail
sysroot=${1:?sysroot required}
headers=${2:?include directory required}
cc=$sysroot/gcc-pass1/bin/x86_64-lfs-linux-gnu-gcc
[[ -d $headers && ! -L $headers ]]
bad=$(find "$headers" ! -type d ! \( -type f -name '*.h' \) -print -quit)
[[ -z $bad ]] || { echo "Unexpected UAPI entry: $bad" >&2; exit 1; }
"$cc" -nostdinc -isystem "$headers" -fsyntax-only -x c - <<'C'
#include <linux/version.h>
#include <linux/types.h>
#include <asm/unistd.h>
_Static_assert(LINUX_VERSION_CODE == KERNEL_VERSION(6,16,1), "wrong headers");
_Static_assert(sizeof(__u64) == 8 && __NR_exit == 60, "wrong ABI");
C
echo "Linux 6.16.1 x86_64 userspace headers verified"
