#!/usr/bin/env bash
# Run a build or test from stdin using only target executables and libraries.
set -euo pipefail
tmp=$(mktemp -d "$PWD/build/root.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
cp -a build/sysroot/usr "$tmp/"
cp -a build/userspace/usr/. "$tmp/usr/"
mounts=()
if [[ ${1:-} == --build ]]; then
    for dir in "$2" "$3"; do
        [[ -d $dir && $(realpath -e "$dir") == "$PWD"/build/*/* ]] || exit 2
    done
    mounts=(--bind "$2" /src --bind "$3" /dest --setenv JOBS "$4")
    shift 4
fi
for layer in "$@"; do
    cp -a "$layer/usr/." "$tmp/usr/"
done
mkdir -p "$tmp"/{lib64,dev,proc,tmp,src,dest,etc,var/{lib,log,cache,spool,tmp},home,root,run/lock,boot,mnt,opt,srv,media}
chmod 1777 "$tmp/var/tmp"
ln -s /run "$tmp/var/run"
ln -s /run/lock "$tmp/var/lock"
ln -s /proc/self/mounts "$tmp/etc/mtab"
printf '127.0.0.1 localhost\n::1 localhost\n' > "$tmp/etc/hosts"
printf 'root:x:0:0:root:/root:/bin/bash\nbuilder:x:%s:%s::/tmp:/bin/bash\n' \
    "$(id -u)" "$(id -g)" > "$tmp/etc/passwd"
printf 'root:x:0:\nbuilder:x:%s:\n' "$(id -g)" > "$tmp/etc/group"
for name in bin lib sbin; do ln -s "usr/$name" "$tmp/$name"; done
bwrap --unshare-all --die-with-parent --new-session --clearenv \
    --setenv PATH /usr/bin:/usr/sbin --setenv LC_ALL C --setenv HOME /tmp \
    --ro-bind "$tmp" / --ro-bind "$PWD/build/sysroot/lib64" /lib64 \
    "${mounts[@]}" \
    --proc /proc --dev /dev --tmpfs /tmp --chdir /tmp /bin/bash -eu -o pipefail
