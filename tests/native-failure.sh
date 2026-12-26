#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d "$PWD/build/negative.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/bootstrap/lfs" "$tmp/build/sources"
cp bootstrap/lfs/{native.sh,common.sh,SHA512SUMS} "$tmp/bootstrap/lfs/"
printf 'corrupt\n' > "$tmp/build/sources/gettext-0.26.tar.xz"
if (cd "$tmp" && bash bootstrap/lfs/native.sh gettext) > "$tmp/log" 2>&1; then
    echo "Accepted corrupt native input" >&2
    exit 1
fi
grep -q 'gettext-0.26.tar.xz: FAILED' "$tmp/log"
[[ ! -e $tmp/build/gettext ]]
echo "Rejected corrupt Gettext archive before publication"

# Give the fixture a matching digest to exercise the prerequisite check offline.
(cd "$tmp/build/sources" && sha512sum gettext-0.26.tar.xz) > "$tmp/bootstrap/lfs/SHA512SUMS"
if (cd "$tmp" && bash bootstrap/lfs/native.sh gettext) > "$tmp/log" 2>&1; then
    echo "Accepted missing native prerequisite" >&2
    exit 1
fi
grep -q 'Missing native prerequisite build/utilities' "$tmp/log"
[[ ! -e $tmp/build/gettext ]]
echo "Rejected missing tools before publication"

# A separate bind mount exposes Bash's fallback getcwd when PWD is stale.
mkdir "$tmp/src" "$tmp/dest"
bash tests/target-root.sh --build "$tmp/src" "$tmp/dest" 1 <<'GUEST'
mkdir /src/nested
cd /src/nested
[[ $(env -u PWD /bin/sh -c 'pwd -P') == /src/nested ]]
echo 'Bash discovered the working directory across a bind mount'
GUEST
