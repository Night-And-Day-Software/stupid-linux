#!/usr/bin/env bash
set -euo pipefail
layers=(build/utilities build/binutils-pass2 build/gcc-pass2)
case $1 in
    gettext) ;;
    bison) layers+=(build/gettext) ;;
    *) exit 2 ;;
esac
layer=${2:-build/$1}
{
    cat <<'GUEST'
[[ $(id -un) == builder && -L /etc/mtab && ! -e /tools ]]
[[ ! -w /usr && ! -w /etc && -w /tmp && ! -e /nix/store ]]
check_elf() {
    local bin=/usr/bin/$1
    readelf -lW "$bin" > headers
    grep -Fq '[Requesting program interpreter: /lib64/ld-linux-x86-64.so.2]' headers
    readelf -dW "$bin" > dynamic
    if grep -E 'RPATH|RUNPATH|NEEDED.*/' dynamic; then exit 1; fi
    /lib64/ld-linux-x86-64.so.2 --list "$bin" > libs
    grep -Eq 'libc.so.6 => /(usr/)?lib/' libs
    awk '$2 == "=>" && $3 !~ /^\/(usr\/)?lib\// {exit 1}' libs
}
GUEST
    cat "tests/$1.guest"
} | bash tests/target-root.sh "${layers[@]}" "$layer"
