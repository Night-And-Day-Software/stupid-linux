SYSROOT := build/sysroot
.PHONY: bootstrap binutils gcc-pass1 linux-headers glibc verify-sources
.PHONY: test test-binutils test-gcc test-headers test-glibc test-boot test-boot-glibc

# Reuse only verified stages. A partially published stage must fail its test.
bootstrap: util-linux

binutils:
	@test -d $(SYSROOT)/tools || bash bootstrap/lfs/binutils.sh
	bash tests/binutils.sh $(SYSROOT)/tools

gcc-pass1: binutils
	@test -d $(SYSROOT)/gcc-pass1 || bash bootstrap/lfs/gcc-pass1.sh
	bash tests/gcc-pass1.sh $(SYSROOT)/gcc-pass1 $(SYSROOT)

linux-headers: gcc-pass1
	@test -d $(SYSROOT)/linux-headers || bash bootstrap/lfs/linux-headers.sh
	bash tests/linux-headers.sh $(SYSROOT) $(SYSROOT)/linux-headers

glibc: linux-headers
	@test -d $(SYSROOT)/usr || bash bootstrap/lfs/glibc.sh
	bash tests/glibc.sh $(SYSROOT) $(SYSROOT)

verify-sources:
	bash bootstrap/lfs/binutils.sh --verify-only
	bash bootstrap/lfs/gcc-pass1.sh --verify-only
	bash bootstrap/lfs/linux-headers.sh --verify-only
	bash bootstrap/lfs/glibc.sh --verify-only
	bash bootstrap/lfs/userspace.sh --verify-only
	bash bootstrap/lfs/utilities.sh --verify-only
	bash bootstrap/lfs/native.sh gettext --verify-only
	bash bootstrap/lfs/native.sh bison --verify-only
	bash bootstrap/lfs/native.sh perl --verify-only
	bash bootstrap/lfs/native.sh python --verify-only
	bash bootstrap/lfs/native.sh texinfo --verify-only
	bash bootstrap/lfs/native.sh util-linux --verify-only

test: test-util-linux

test-binutils:
	bash tests/bootstrap.sh
	bash tests/binutils.sh $(SYSROOT)/tools

test-gcc: test-binutils
	bash tests/gcc-pass1.sh $(SYSROOT)/gcc-pass1 $(SYSROOT)

test-headers: test-gcc
	bash tests/linux-headers.sh $(SYSROOT) $(SYSROOT)/linux-headers

test-glibc: test-headers
	bash tests/glibc.sh $(SYSROOT) $(SYSROOT)
	bash tests/incomplete-sysroot.sh $(SYSROOT)

test-boot: test-binutils
	bash tests/boot.sh

test-boot-glibc: test-glibc
	bash tests/boot.sh glibc

.PHONY: libstdcxx test-libstdcxx
libstdcxx: glibc
	@test -d $(SYSROOT)/gcc-pass1/x86_64-lfs-linux-gnu/include/c++/15.2.0 || bash bootstrap/lfs/libstdcxx.sh
	bash tests/libstdcxx.sh $(SYSROOT) $(SYSROOT)

test-libstdcxx: test-glibc
	bash tests/libstdcxx.sh $(SYSROOT) $(SYSROOT)

.PHONY: test-boot-libstdcxx
test-boot-libstdcxx: test-libstdcxx
	bash tests/boot.sh libstdcxx

.PHONY: userspace test-userspace test-boot-userspace
userspace: libstdcxx
	@test -d build/userspace || bash bootstrap/lfs/userspace.sh
	bash tests/userspace.sh build/userspace

test-userspace: test-libstdcxx
	bash tests/userspace.sh build/userspace

test-boot-userspace: test-userspace
	bash tests/boot.sh userspace

.PHONY: binutils-pass2 test-binutils-pass2
binutils-pass2: userspace
	@test -d build/binutils-pass2 || bash bootstrap/lfs/binutils-pass2.sh
	bash tests/binutils-pass2.sh

test-binutils-pass2: test-userspace
	bash tests/binutils-pass2.sh

.PHONY: utilities test-utilities
utilities: userspace
	@test -d build/utilities || bash bootstrap/lfs/utilities.sh
	bash tests/utilities.sh

test-utilities: test-userspace
	bash tests/utilities.sh

.PHONY: gcc-pass2 test-gcc-pass2
gcc-pass2: binutils-pass2 utilities
	@test -d build/gcc-pass2 || bash bootstrap/lfs/gcc-pass2.sh
	bash tests/gcc-pass2.sh

test-gcc-pass2: test-binutils-pass2 test-utilities
	bash tests/gcc-pass2.sh

NATIVE := gettext bison perl python texinfo util-linux
.PHONY: $(NATIVE) $(addprefix test-,$(NATIVE))
gettext: gcc-pass2
bison: gettext
perl python: bison
texinfo: perl python
util-linux: texinfo
$(NATIVE):
	bash bootstrap/lfs/native.sh $@ --verify-only
	@test -d build/$@ || bash bootstrap/lfs/native.sh $@
	bash tests/native.sh $@

test-gettext: test-gcc-pass2 test-native-failure
.PHONY: test-native-failure
test-native-failure:
	bash tests/native-failure.sh
test-bison: test-gettext
test-perl test-python: test-bison
test-texinfo: test-perl test-python
test-util-linux: test-texinfo
$(addprefix test-,$(NATIVE)):
	bash tests/native.sh $(@:test-%=%)
