#!/usr/bin/env bash
# Run a test from stdin using only target executables and libraries.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cp -a build/sysroot/usr "$tmp/"
cp -a build/userspace/usr/. "$tmp/usr/"
for layer in "$@"; do
    cp -a "$layer/usr/." "$tmp/usr/"
done
bwrap --unshare-all --die-with-parent --new-session --clearenv \
    --setenv PATH /usr/bin:/usr/sbin --setenv LC_ALL C --setenv HOME /tmp \
    --ro-bind "$tmp/usr" /usr --ro-bind "$PWD/build/sysroot/lib64" /lib64 \
    --symlink usr/bin /bin --symlink usr/lib /lib --symlink usr/sbin /sbin \
    --proc /proc --dev /dev --tmpfs /tmp --chdir /tmp /bin/bash -eu -o pipefail
