#!/usr/bin/env bash
set -e
stage=utilities
source "$(dirname "$0")/common.sh"
mapfile -t urls < bootstrap/lfs/utilities.urls
for url in "${urls[@]}"; do fetch "$url"; done
[[ ${1:-} != --verify-only ]] || exit 0
require_absent "$out/utilities"
bash tests/glibc.sh "$sysroot" "$sysroot"

build_utility() (
    archive=${1##*/}
    name=${archive%%-*}
    extract "$archive"
    cd "$work/${archive%.tar.*}"
    options=()
    case $name in
        diffutils) options+=(gl_cv_func_strcasecmp_works=yes) ;;
        file)
            mkdir host
            (cd host && bash ../configure --disable-bzlib --disable-libseccomp \
                --disable-xzlib --disable-zlib && make -j1)
            export FILE_COMPILE=$PWD/host/src/file
            ;;
        gawk) sed -i 's/extras//' Makefile.in ;;
        make) options+=(--without-guile) ;;
        xz) options+=(--disable-static) ;;
    esac
    guess=$(find . -name config.guess -print -quit)
    CFLAGS='-O1 -g0' bash configure --prefix=/usr --host="$target" \
        --build="$(sh "$guess")" --disable-nls "${options[@]}"
    make -j1 FILE_COMPILE="${FILE_COMPILE:-}"
    make DESTDIR="$work/install/$name" FILE_COMPILE="${FILE_COMPILE:-}" install
)
active=0
failed=0
for url in "${urls[@]}"; do
    build_utility "$url" > "$work/${url##*/}.log" 2>&1 &
    active=$((active + 1))
    if (( active >= jobs )); then
        wait -n || failed=1
        active=$((active - 1))
    fi
done
while (( active )); do
    wait -n || failed=1
    active=$((active - 1))
done
if (( failed )); then
    tail -n 6 "$work/"*.log >&2
    exit 1
fi
mkdir "$work/stage"
for dir in "$work/install/"*; do cp -a "$dir/." "$work/stage/"; done
find "$work/stage/usr/lib" -name '*.la' -delete
ln -sf gawk "$work/stage/usr/bin/awk"
bash "$root/tests/utilities.sh" "$work/stage"
mv -T "$work/stage" "$out/utilities"
