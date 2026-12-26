#!/usr/bin/env bash
set -euo pipefail
source bootstrap/lfs/native-layers.sh
stage=$1
source bootstrap/lfs/common.sh
archive=$package.tar.xz
if [[ ${2:-} == --verify-only ]]; then
    case $stage in
        perl) base=https://www.cpan.org/src/5.0 ;;
        python) base=https://www.python.org/ftp/python/${package#Python-} ;;
        util-linux) base=https://cdn.kernel.org/pub/linux/utils/util-linux/v2.41 ;;
        *) base=https://mirrors.kernel.org/gnu/$stage ;;
    esac
    fetch "$base/$archive"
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
