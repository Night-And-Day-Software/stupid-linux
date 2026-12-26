<img src="assets/icon.svg" width="64" height="64" alt="">

# stupid linux

**Declare your system. Own your workflow.**

An independent x86_64 Linux distribution in early bootstrap development.
The intended base pairs glibc and OpenRC with a conventional filesystem,
binary packages and Lua system configuration. No installable release yet.

- [Architecture and proposed interfaces](docs/architecture.md)
- [Milestones and verification record](docs/status.md)
- [Contributor and language guidelines](AGENTS.md)

## First bootstrap stage

Use a private, writable checkout without spaces on x86_64 Linux as a normal
user. The checkout and temporary directory must permit execution. Provide
Bash, GNU Make, GCC and G++, host Binutils, GNU coreutils, flock, curl, gawk,
sed, grep, diffutils, findutils, Perl, Bison, Flex, M4, Texinfo and Python
3.12+ with xz support. Run from the repository root.

```sh
make verify-sources
make bootstrap JOBS=2
make test
```

The first command downloads all pinned sources, including GNU Binutils 2.45 over HTTPS if absent and checks
the Binutils archive against the [Sourceware release digest](https://sourceware.org/pub/binutils/releases/sha512.sum).
This verifies a pinned checksum, not a release signature. The bootstrap
command also verifies sources and follows [LFS pass one](https://www.linuxfromscratch.org/lfs/view/12.4/chapter05/binutils-pass1.html).
It stages and smoke-tests the tools before publishing to
`build/sysroot/tools`. No host installation or disk setup is required.
Existing tools are protected against overwrite. To rebuild, move the entire
ignored `build/` directory aside while no build is running. A moved toolchain
can contain absolute paths and should not be reused at a different location.

The test suite rejects a corrupt cache fixture and assembles, links and runs
an ELF executable that uses the Linux exit syscall. This checks the cross
tools before a target C compiler or libc is available.

## Diskless guest check

With GNU cpio, QEMU x86_64 and a trusted test kernel supporting an uncompressed
initramfs, serial console and ACPI poweroff, run

```sh
make test-boot KERNEL=/absolute/path/to/bzImage
```

This builds a disposable initramfs using the new cross-tools. QEMU uses CPU
emulation with no network or disk image. The fixture checks its PID, writes
to the serial console and requests poweroff. The test requires both the
guest message and kernel shutdown log within 60 seconds. This exercises
direct kernel boot only. It does not test GRUB, an ISO or OpenRC.

## GCC pass one

After Binutils, run the following from the same checkout.

```sh
make gcc-pass1 JOBS=2
make test-gcc
```

The [LFS cross compiler](https://www.linuxfromscratch.org/lfs/view/12.4/chapter05/gcc-pass1.html)
uses GCC 15.2.0 with GMP 6.3.0, MPFR 4.2.2 and MPC 1.3.1 built in-tree.
Check the [GCC release hashes](https://gcc.gnu.org/pub/gcc/releases/gcc-15.2.0/sha512.sum)
and [prerequisite checksums](https://github.com/crosstool-ng/crosstool-ng/tree/master/packages)
when updating pins. The temporary compiler lives under
`build/sysroot/gcc-pass1` and uses the existing cross assembler and linker in
`build/sysroot/tools`. The separate prefix allows the compiler to be staged
and tested without overwriting Binutils. Host compiler executables are built
with optimization and debugging disabled to reduce bootstrap resource use.

The test compiles freestanding C and C++ translation units and exercises a
128-bit division helper from the target's static libgcc. This stage omits
libstdc++, threading and shared libraries. Use `KEEP_FAILED=1` to retain a
failed stage's working directory for diagnosis. A new invocation always uses
fresh sources and a new object directory.

## Linux API headers

After GCC pass one, run `make linux-headers JOBS=2` and `make test-headers`.
The [Linux 6.16.1 archive](https://cdn.kernel.org/pub/linux/kernel/v6.x/sha256sums.asc)
supplies the userspace API for this LFS toolchain. The stage keeps the
exported headers in `build/sysroot/linux-headers` for glibc staging.
The test disables standard include paths and checks the version, integer
width and x86_64 syscall numbering. This step does not build the boot kernel.
