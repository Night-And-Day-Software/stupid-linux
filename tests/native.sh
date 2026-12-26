#!/usr/bin/env bash
set -euo pipefail
source bootstrap/lfs/native-layers.sh
layer=${2:-build/$1}
if [[ -n $(find "$layer" -mindepth 1 -maxdepth 1 ! -name usr -print -quit) ]]; then
    echo "Unexpected files outside usr in $layer" >&2
    exit 1
fi
{
    cat <<'GUEST'
[[ $(id -un) == builder && -L /etc/mtab && ! -e /tools ]]
[[ ! -w /usr && ! -w /etc && -w /tmp && ! -e /nix/store ]]
check_elf() {
    local bin=/usr/bin/$1
    readelf -lW "$bin" > headers
    grep -Fq '[Requesting program interpreter: /lib64/ld-linux-x86-64.so.2]' headers
    readelf -dW "$bin" > dynamic
    if grep -E 'NEEDED.*/' dynamic; then exit 1; fi
    if [[ $1 == perl ]]; then
        [[ $(awk '/RPATH|RUNPATH/ {print $NF}' dynamic) == '[/usr/lib/perl5/5.42/core_perl/CORE]' ]]
    elif grep -E 'RPATH|RUNPATH' dynamic; then exit 1; fi
    /lib64/ld-linux-x86-64.so.2 --list "$bin" > libs
    grep -Eq 'libc.so.6 => /(usr/)?lib/' libs
    awk '$2 == "=>" && $3 !~ /^\/(usr\/)?lib\// {exit 1}' libs
}
GUEST
    cat "tests/$1.guest"
} | bash tests/target-root.sh "${layers[@]}" "$layer"
