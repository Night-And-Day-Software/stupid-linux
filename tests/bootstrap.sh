#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/bootstrap/lfs" "$tmp/build/sources"
cp bootstrap/lfs/{binutils.sh,common.sh,SHA512SUMS} "$tmp/bootstrap/lfs/"
printf 'corrupt\n' > "$tmp/build/sources/binutils-2.45.tar.xz"
if bash "$tmp/bootstrap/lfs/binutils.sh" --verify-only > "$tmp/log" 2>&1; then
    echo "Corrupt source accepted" >&2
    exit 1
fi
grep -q 'binutils-2.45.tar.xz: FAILED' "$tmp/log"
echo "Rejected corrupt cached archive"

# An unrelated valid digest must never satisfy a missing pin.
sed -i "s/binutils-2.45/other-2.45/" "$tmp/bootstrap/lfs/SHA512SUMS"
if bash "$tmp/bootstrap/lfs/binutils.sh" --verify-only > "$tmp/log" 2>&1; then
    echo "Missing checksum accepted" >&2
    exit 1
fi
grep -q "no properly formatted checksum" "$tmp/log"
echo "Rejected missing checksum"

exec 9>"$tmp/build/bootstrap.lock"
flock -n 9
if bash "$tmp/bootstrap/lfs/binutils.sh" --verify-only > "$tmp/log" 2>&1; then
    echo "Concurrent bootstrap accepted" >&2
    exit 1
fi
grep -q 'Another bootstrap is running' "$tmp/log"
echo "Rejected concurrent bootstrap"
