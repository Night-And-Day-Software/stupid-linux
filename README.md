# stupid linux

**Declare your system. Own your workflow.**

An independent x86_64 Linux distribution in early bootstrap development.
The intended base pairs glibc and OpenRC with a conventional filesystem,
binary packages and Lua system configuration. No installable release yet.

- [Architecture and proposed interfaces](docs/architecture.md)
- [Milestones and verification record](docs/status.md)
- [Contributor and language guidelines](AGENTS.md)

## Bootstrap the cross toolchain

Use a private, writable checkout without spaces on x86_64 Linux as a normal
user. The checkout and temporary directory must permit execution. Provide
Bash, GNU Make, GCC and G++, host Binutils, GNU coreutils, flock, curl, gawk,
sed, grep, diffutils, findutils, Perl, Bison, Flex, M4, patch, Texinfo, gettext, ncurses tic and Python
3.12+ with xz support. Run from the repository root.

```sh
make verify-sources
make bootstrap JOBS=2
make test
```

The optional first command fetches all pinned inputs over HTTPS and checks
SHA-512 digests. Bootstrap verifies the inputs it needs before extraction.
These checks do not verify release signatures. Use a trusted host and checkout.
These early builds run as your user without a network or filesystem sandbox.

`make bootstrap` builds through temporary util-linux. Each stage tests its prerequisites
and reuses installed outputs that pass the smoke tests. For individual stages
use the targets below. Test targets run without fetching or building stages.

| Build through | Test through | Output under build/sysroot |
| --- | --- | --- |
| `make binutils` | `make test-binutils` | tools |
| `make gcc-pass1` | `make test-gcc` | gcc-pass1 |
| `make linux-headers` | `make test-headers` | linux-headers |
| `make glibc` | `make test-glibc` | usr, lib, lib64 and supporting paths |
| `make libstdcxx` | `make test-libstdcxx` | usr/lib and gcc-pass1 target headers |
| `make userspace` | `make test-userspace` | Separate tree at `build/userspace` |

No host installation or disk setup is required. The bootstrap sysroot includes
host tools and cannot be shipped as a root filesystem. After changing source
pins, build flags or checkout location, or if publication was interrupted,
move the entire ignored `build/` directory aside with no active builds and
rebuild. Tests do not detect every stale input. Publication across multiple
glibc directories is not atomic.

The [Binutils stage](https://www.linuxfromscratch.org/lfs/view/12.4/chapter05/binutils-pass1.html)
uses [Sourceware's digest](https://sourceware.org/pub/binutils/releases/sha512.sum).
Tests cover checksum and lock failures and run a cross-assembled Linux executable.

## Diskless guest check

With GNU cpio, QEMU x86_64 and a trusted test kernel supporting an uncompressed
initramfs, serial console and ACPI poweroff, run

```sh
make test-boot KERNEL=/absolute/path/to/bzImage
make test-boot-glibc KERNEL=/absolute/path/to/bzImage
make test-boot-libstdcxx KERNEL=/absolute/path/to/bzImage
```

The first fixture uses assembly. The second boots a dynamically linked C
program with the target loader and libc in a disposable initramfs. The third adds libm and libstdc++ and runs the
dynamic C++ probe without throwing exceptions. QEMU uses CPU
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

## glibc

The [LFS glibc stage](https://www.linuxfromscratch.org/lfs/view/12.4/chapter05/glibc.html)
cross-compiles glibc 2.42 with a Linux 5.4 minimum, the reviewed
[FHS patch](https://www.linuxfromscratch.org/patches/lfs/12.4/glibc-2.42-fhs-1.patch)
and the exported Linux headers. The [glibc archive digest](https://github.com/crosstool-ng/crosstool-ng/blob/master/packages/glibc/2.42/chksum)
is pinned alongside the patch. Libraries live under `/usr/lib` with the
x86_64 interpreter available as `/lib64/ld-linux-x86-64.so.2`.

The tests check startup object paths and ELF metadata, then invoke the target
loader explicitly with its own library directory. On the build host, running a
dynamic target executable directly could select the host loader. Use the
diskless guest test to exercise the target interpreter path in isolation.

## Target libstdc++

The [LFS C++ library stage](https://www.linuxfromscratch.org/lfs/view/12.4/chapter05/gcc-libstdc++.html)
reuses the pinned GCC 15.2.0 archive. It installs libraries under `usr/lib`
and headers in the cross compiler's target include directory. This matches
the separate GCC pass-one prefix used here. The C++17 ABI fixture is test
code for the upstream C++ runtime. It checks dynamic library selection,
standard containers and static exception handling. Dynamic exception unwinding
crashes with pass-one libgcc. Use the native pass-two toolchain for threads
and exceptions across shared libraries.

## Temporary userspace

`make userspace JOBS=6` reuses the cross toolchain and splits the job budget
between GNU Coreutils 9.7 and ncurses 6.5 followed by GNU Bash 5.3.
With one job the builds run sequentially. A host ncurses `tic` compiles the
target terminal database. The cross compiler builds the guest programs.
The temporary root under `build/userspace` includes the target loader and
runtime libraries. It is a disposable build output, separate from the sysroot.
Move it aside before rebuilding this stage after toolchain changes.

`make test-userspace` checks the shell, dependencies of all ELF commands and
a sorting pipeline through the target loader. This bootstrap configuration
omits translations for Bash and Coreutils and the ncurses C++ bindings.
It is intended for early bring-up only.

Run `make test-boot-userspace KERNEL=/absolute/path/to/bzImage` to boot
the temporary tree in diskless QEMU. Bash runs a PID 1 script that exercises
pipelines, file operations, checksums, sh and terminal lookup. It then execs
the glibc test helper to power off. This is a scripted test without a login.

## Target-native tools

Install Bubblewrap on the host with unprivileged user namespaces available
for the following tests. The runner combines the target sysroot's usr tree,
temporary userspace and selected build outputs into a disposable test root.
It mounts that tree read-only with isolated namespaces and writable tmpfs.
Builds through GCC pass two still run on the host. Later native builds use the same isolation as the tests.

`make binutils-pass2` builds target-native Binutils 2.45 under
`build/binutils-pass2`. Run `make test-binutils-pass2` to assemble, link and
execute an x86_64 program without access to the host toolchain.

### Temporary build utilities

`make utilities JOBS=4` builds up to four packages concurrently. Each package
uses a separate source and installation directory. The stage merges them into
`build/utilities` and tests the result before publication. It uses the
[Chapter 6 sources](https://www.linuxfromscratch.org/lfs/view/12.4/chapter06/chapter06.html)
listed in `bootstrap/lfs/utilities.urls`. A host build of file generates
the magic database. Diffutils uses the LFS strcasecmp cross-configuration
setting because configure cannot run a target locale probe.

`make test-utilities` runs Diffutils, file, Findutils, Gawk, Grep, Gzip,
M4, Make, Patch, Sed, Tar and XZ against temporary files inside Bubblewrap.
The test checks a patch round trip, text processing, a Make recipe, ELF
identification and lossless compression. It does not exercise every locale.

### GCC pass two

`make gcc-pass2 JOBS=4` builds a temporary native GCC 15.2.0 toolchain
under `build/gcc-pass2`. It reuses the pinned GCC, GMP, MPFR and MPC
sources. The compiler itself is built without optimization or debug symbols
to reduce bootstrap time. The pass-one cross compiler remains separate.

`make test-gcc-pass2` runs the assembled native tools inside Bubblewrap.
It compiles and runs a C executable, then builds a C++ shared library and
a threaded program that catches an exception thrown by that library. The
test checks for dynamic dependencies on libgcc_s and libstdc++. This is a
temporary bootstrap compiler. A full native rebuild and upstream test suites
are still required before release.

### Temporary native base

Run `make gettext JOBS=4` and `make bison JOBS=4` for the first two layers, or use
`make bootstrap JOBS=4`. The build targets fetch missing archives and check
SHA-512 before starting the offline stage. To build strictly from cache
after GCC pass two, run `bash bootstrap/lfs/native.sh gettext` then
`bash bootstrap/lfs/native.sh bison` with no existing output for either.
Run `make test-gettext` or `make test-bison` to check installed layers.

The [LFS 12.4 Chapter 7](https://www.linuxfromscratch.org/lfs/view/12.4/chapter07/chapter07.html)
builds use a read-only copy of target usr, overlaid with userspace, utilities,
Binutils pass two, GCC pass two and prior native layers. Bubblewrap provides
private namespaces, a minimal root and builder account database, /proc, /dev,
scratch /tmp and writable /src and /dest for builds. No host tools or network
are provided inside. These accounts exist only in the disposable root.
Staged outputs are tested in a separate root before rename to `build/gettext`
or `build/bison`. Space is needed for a temporary copy of the assembled tree.

Gettext 0.26 builds with shared libraries disabled and C optimization off
for bootstrap speed. Only msgfmt, msgmerge and xgettext are retained. Bison
3.8.2 installs through DESTDIR. Both GNU archives matched the book's source
list and their detached signatures were checked against the GNU keyring at
pin review. Both tools use GPLv3 or later. Bison's parser skeletons have a
special exception. Routine builds verify the pinned digests only.

After Bison, use `make -j2 perl python JOBS=3` to run two independent
builds with three compiler jobs each. Then run `make texinfo JOBS=4`.
The corresponding checks are `make test-perl`, `make test-python` and
`make test-texinfo`. The same offline script accepts each stage name.
If an old Bash fails the bind-mount working directory check, rebuild the
temporary userspace before building the native layers.

* Perl 5.42.0 uses the LFS shared library layout. Its only allowed runtime
  search path is `/usr/lib/perl5/5.42/core_perl/CORE`. Use upstream's
  `install.perl` to omit manuals in this temporary root. The CPAN source
  matched its published SHA-256 and the LFS list. It is available under
  the Artistic License or GPLv1 or later.
* Python 3.13.18 supersedes the book's 3.13.7 following the
  [LFS security advisories](https://www.linuxfromscratch.org/lfs/advisories/12.4.html).
  The [Python release](https://www.python.org/downloads/release/python-31318/)
  SHA-256 and Thomas Wouters' detached signature were checked. The PSF
  License Version 2 applies with additional notices in the archive.
  The interpreter omits ensurepip, static libpython and optional extensions
  including SSL, ctypes, readline, zlib and bz2. Both temporary interpreters
  use unoptimized C builds for speed.
* Texinfo 7.2 matched the book's source list and its GNU signature was
  checked with the GNU keyring. The tools use GPLv3 or later.

`make util-linux JOBS=4` adds util-linux 2.41.1 after Texinfo. Its
[upstream archive](https://cdn.kernel.org/pub/linux/utils/util-linux/v2.41/)
matched the kernel.org SHA-256 and LFS list. The uncompressed tar signature
verified with Karel Zak's key. Licensing varies by component, as detailed in
the archive's README.licensing. This stage disables ownership changes and
setuid/setgid installation and puts commands under /usr/bin and /usr/sbin.
It omits login, su, several other privileged programs, Python bindings and
manuals. `make test-util-linux` inspects namespace mounts and tests UUID
generation and byte dumps without attaching or modifying disks.
