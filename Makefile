SYSROOT := build/sysroot
.PHONY: bootstrap binutils gcc-pass1 linux-headers glibc verify-sources
.PHONY: test test-binutils test-gcc test-headers test-glibc test-boot test-boot-glibc

# Reuse only verified stages. A partially published stage must fail its test.
bootstrap: glibc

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

test: test-glibc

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
