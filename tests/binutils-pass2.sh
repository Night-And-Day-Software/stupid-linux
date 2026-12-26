#!/usr/bin/env bash
set -euo pipefail
bash tests/target-root.sh "${1:-build/binutils-pass2}" <<'GUEST'
[[ $(as --version) == *2.45* ]]
printf '.global _start\n_start: mov $60, %%eax; mov $42, %%edi; syscall\n' > exit.s
as --64 exit.s -o exit.o
ld -o probe exit.o
readelf -h probe > header
status=0
./probe || status=$?
[[ $status == 42 ]]
echo 'Target assembler and linker passed'
GUEST
