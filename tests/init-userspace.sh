#!/bin/bash
set -euo pipefail
export PATH=/usr/bin LC_ALL=C TERM=xterm
[[ $$ == 1 && $BASH_VERSION == 5.3.* ]]
mkdir /work
cd /work
printf 'beta\nalpha\nbeta\n' | sort | uniq > sorted
cp sorted copy
mv copy result
[[ $(cat result) == $'alpha\nbeta' ]]
sha256sum result > digest
sha256sum -c digest
rm result
[[ ! -e result ]]
/bin/sh -c 'test -s /work/sorted'
tput clear > terminal
[[ -s terminal ]]
echo "stupid-linux: Bash PID 1 and Coreutils pipeline passed"
exec /shutdown
