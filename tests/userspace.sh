#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
unset TERMINFO TERMINFO_DIRS
root=$(realpath "${1:?userspace root required}")
loader=$root/lib64/ld-linux-x86-64.so.2
[[ $(readlink "$root/bin/sh") == bash ]]
[[ -s $root/usr/lib/libc.so.6 && -s $root/usr/lib/libncursesw.so.6 ]]
run_target() {
    "$loader" --inhibit-cache --library-path "$root/usr/lib" "$root/usr/bin/$1" "${@:2}"
}
for tool in bash cat cp mkdir mv rm sort uniq sha256sum hostname tput; do
    [[ -x $root/usr/bin/$tool ]] || { echo "Missing $tool" >&2; exit 1; }
done
for tool in "$root"/usr/{bin,sbin}/*; do
    [[ $(head -c 4 "$tool") == $'\x7fELF' ]] || continue
    deps=$("$loader" --inhibit-cache --library-path "$root/usr/lib" --list "$tool")
    while read -r name arrow file rest; do
        if [[ $arrow == "=>" && $(realpath -e "$file") != "$root/usr/lib/"* ]]; then
            echo "External dependency for $tool: $name" >&2
            exit 1
        fi
    done <<< "$deps"
done
[[ $(run_target bash --noprofile --norc -c 'printf "%s" "$BASH_VERSION"') == 5.3.* ]]
[[ $(run_target sort --version) == *'9.7'* ]]
[[ $(printf 'b\na\nb\n' | run_target sort | run_target uniq) == $'a\nb' ]]
[[ -s $root/usr/share/terminfo/x/xterm ]]
if [[ $(run_target bash "$root/usr/bin/ncursesw6-config" --terminfo-dirs) != /usr/share/terminfo ]]; then
    echo "Unexpected terminal search path" >&2
    exit 1
fi
TERMINFO="$root/usr/share/terminfo" TERM=xterm run_target tput clear >/dev/null
echo "Target Bash, Coreutils and terminal database verified"
