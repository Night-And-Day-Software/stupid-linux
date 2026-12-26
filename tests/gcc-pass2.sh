#!/usr/bin/env bash
set -euo pipefail
bash tests/target-root.sh build/utilities build/binutils-pass2 "${1:-build/gcc-pass2}" <<'GUEST'
[[ $(gcc -dumpmachine) == x86_64-lfs-linux-gnu ]]
[[ $(gcc -dumpfullversion) == 15.2.0 ]]
[[ $(g++ -dumpfullversion) == 15.2.0 ]]
printf '#include <stdio.h>\nint main(void) { puts("native C"); }\n' |
    cc -O2 -x c - -o hello
[[ $(./hello) == 'native C' ]]
cat > throw.cc <<'CPP'
#include <stdexcept>
extern "C" void fail() { throw std::runtime_error("caught"); }
CPP
cat > main.cc <<'CPP'
#include <iostream>
#include <stdexcept>
#include <thread>
extern "C" void fail();
int main() {
    int result = 0;
    std::thread worker([&] { result = 42; });
    worker.join();
    if (result != 42) return 1;
    try { fail(); }
    catch (const std::runtime_error& e) {
        std::cout << e.what() << '\n';
        return 0;
    }
    return 2;
}
CPP
g++ -fPIC -shared throw.cc -o libthrow.so
g++ -std=c++17 -pthread main.cc -L. -lthrow -o probe
[[ $(LD_LIBRARY_PATH=/tmp ./probe) == caught ]]
readelf -d probe > dynamic
grep -F 'libgcc_s.so.1' dynamic
grep -F 'libstdc++.so.6' dynamic
if grep -E 'RPATH|RUNPATH|/nix/store' dynamic; then exit 1; fi
echo 'Native C, C++ threads and shared-library exception handling passed'
GUEST
