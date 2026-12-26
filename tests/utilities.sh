#!/usr/bin/env bash
set -euo pipefail
bash tests/target-root.sh "${1:-build/utilities}" <<'GUEST'
printf 'alpha\n' > old
sed s/alpha/beta/ old > new
status=0
diff -u old new > change || status=$?
[[ $status == 1 ]]
patch old < change
cmp old new
[[ $(find . -name new | grep new | awk -F/ '{print $2}') == new ]]
[[ $(echo 'eval(6*7)' | m4) == 42 ]]
printf 'all:\n\t@echo built\n' > Makefile
[[ $(make) == built ]]
tar cf archive.tar old new
gzip -c archive.tar | gzip -dc | xz | xz -dc | cmp - archive.tar
file /bin/bash | grep ELF
echo 'Temporary build utilities passed'
GUEST
