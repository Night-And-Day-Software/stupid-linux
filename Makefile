.PHONY: bootstrap verify-sources test
bootstrap:
	bash bootstrap/lfs/binutils.sh

verify-sources:
	bash bootstrap/lfs/binutils.sh --verify-only

test:
	bash tests/bootstrap.sh
	bash tests/binutils.sh build/sysroot/tools

.PHONY: test-boot
test-boot: test
	bash tests/boot.sh
