.PHONY: bootstrap verify-sources test
bootstrap:
	bash bootstrap/lfs/binutils.sh

verify-sources:
	bash bootstrap/lfs/binutils.sh --verify-only
	bash bootstrap/lfs/gcc-pass1.sh --verify-only
	bash bootstrap/lfs/linux-headers.sh --verify-only

test:
	bash tests/bootstrap.sh
	bash tests/binutils.sh build/sysroot/tools

.PHONY: test-boot
test-boot: test
	bash tests/boot.sh

.PHONY: gcc-pass1 test-gcc
gcc-pass1:
	bash bootstrap/lfs/gcc-pass1.sh

test-gcc: test
	bash tests/gcc-pass1.sh build/sysroot/gcc-pass1 build/sysroot

.PHONY: linux-headers test-headers
linux-headers:
	bash bootstrap/lfs/linux-headers.sh

test-headers: test-gcc
	bash tests/linux-headers.sh build/sysroot build/sysroot/linux-headers
