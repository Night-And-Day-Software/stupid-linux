#!/usr/bin/env bash
set -euo pipefail
layers=(build/utilities build/binutils-pass2 build/gcc-pass2)
case $1 in
    gettext) package=gettext-0.26 ;;
    bison) package=bison-3.8.2; layers+=(build/gettext) ;;
    *) exit 2 ;;
esac
stage=$1
source bootstrap/lfs/common.sh
archive=$package.tar.xz
if [[ ${2:-} == --verify-only ]]; then
    fetch "https://mirrors.kernel.org/gnu/$stage/$archive"
    exit
fi
require_absent "$out/$stage"
verify_file "$out/sources" "$archive"
for layer in "${layers[@]}"; do
    [[ -d $layer/usr ]] || { echo "Missing native prerequisite $layer" >&2; exit 1; }
done
extract "$archive"
mkdir "$work/install"
bash tests/target-root.sh --build "$work/$package" "$work/install" "$jobs" "${layers[@]}" \
    < "bootstrap/lfs/$stage.guest"
bash tests/native.sh "$stage" "$work/install"
mv -T "$work/install" "$out/$stage"
