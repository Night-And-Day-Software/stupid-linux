# Delivery gates

No release has been qualified. Each gate requires recorded results.

| Phase | Acceptance evidence | State |
| --- | --- | --- |
| 1 Foundation | Clean source build, native compiler builds and runs a glibc program, no host runtime paths, QEMU serial login on ext4 and Btrfs with openrc-init PID 1, clean reboot | Temporary native tools through util-linux verified |
| 2 Packages | Offline isolated rebuild, signed local and remote round trips, solver conflict fixtures, rejected tampering, interrupted upgrades restored at each journal boundary | Pending |
| 3 System | Schema and import failure tests, idempotent second apply, drift detection, manual roots preserved, boot recovery and ext4 file restore drills | Pending |
| 4 Install | Measured hybrid ISO, BIOS and UEFI QEMU offline install and reboot, guided and manual paths, cancellation leaves disk unchanged, LUKS2 and Ventoy checks | Pending |
| 5 Hardware | Publish model, kernel, firmware and results for physical GPU, network, audio, storage, power, USB and display tests separately from VM data | Pending |
| 6 Development | Two conflicting compiler versions coexist, locked offline rebuild runs project tests, host state unchanged, editor schema fixtures pass | Pending |
| 7 Release | Signed SBOM, license review, vulnerability audit, staged upgrade and rollback from prior snapshot, benchmark comparisons, security update and key rotation drills | Pending |

Record source revisions, commands, environment and failures with each milestone.
No package may leave testing without verified inputs, isolated build logs,
dependency closure, package tests and install, upgrade and removal checks.

### Phase 1a — cross Binutils

On x86_64 NixOS with host GCC 15.3.0, a clean-cache source fetch and
`make verify-sources` passed. `make bootstrap JOBS=3` built Binutils 2.45.
The installed linker reported the checkout's build/sysroot. `make test`
rejected a corrupt archive and concurrent build and ran the cross-linked
ELF with exit status 42. A second bootstrap refused to overwrite the tools.
This is a smoke test, not the full GNU testsuite. Assembly is confined to
test fixtures because the target compiler and libc were unavailable at that stage.

At this point there was no
native toolchain, target kernel, installed root, OpenRC boot or ISO yet.

### Phase 1b — diskless test fixture

`make test-boot KERNEL=/run/current-system/kernel` on the same host used
QEMU 10.2.4 TCG and a host-provided Linux 7.4 kernel. The guest printed
`stupid-linux: cross-linked init is PID 1` and `reboot: Power down`.
This verifies the cross-linked test executable in a VM only. The kernel is
external test input and is never packaged.

### Shared bootstrap stages

Rebuilt Binutils in a fresh output tree with the shared verification,
extraction and lock functions on the same host. The staged executable
returned 42. `make test` also rejected a missing pin, corrupted cache and
concurrent bootstrap.

### Phase 1c — GCC pass one

On x86_64 NixOS with GCC 15.3.0, `make verify-sources` and
`make gcc-pass1 JOBS=4` passed. Both the staged probe and `make test-gcc`
verified GCC 15.2.0, target triple, sysroot, cross assembler and linker,
then ran a freestanding C and C++ executable linked against static libgcc.
This is a host-side cross compiler. Native GCC and libstdc++ remain pending.

### Phase 1d — Linux userspace API

Built the Linux 6.16.1 headers with four jobs on the same host.
`make verify-sources test-headers` passed using the installed compiler.
A copy with a changed version macro failed the compile-time version check.
The kernel archive was cross-checked against kernel.org's SHA-256 list.

### Phase 1e — cross glibc

On the same x86_64 NixOS host, glibc 2.42 built with four jobs and passed
the staged loader test. `make verify-sources bootstrap test` verified the
cache, reused the installed stages, checked the default GCC search paths
and ran the target dynamic loader with its own libc. A fixture missing
libc.so.6 was rejected. These are smoke tests only. The complete GCC and
glibc upstream suites have not run. Next comes target libstdc++ and the
temporary userspace. A native compiler, distribution kernel, installed
root filesystem and OpenRC boot remain pending.

### Phase 1f — glibc guest check

`make test-boot test-boot-glibc KERNEL=/run/current-system/kernel` passed
under QEMU 10.2.4 TCG with the host Linux 7.4 kernel. Both guests powered
down. The second guest printed `stupid-linux: glibc 2.42 init is PID 1`.
Its initramfs contained the C ABI probe, target loader, libc and library
links. This exercises dynamic loading without the host's userspace.
The probe is a test fixture and the release boot gate remains open.

### Phase 1g — target libstdc++

Built from the pinned GCC 15.2.0 source with four jobs. The staged test
initially failed under -Werror on a discarded return value. After correcting
the fixture, GDB traced a dynamic exception crash to uw_init_context_1 in
pass-one libgcc. That unwinder was built without libc. The corrected staged
tests passed and publication resumed from the retained stage. Installed
`make bootstrap test` passed for dynamic sorting and streams and a fully
static exception catch. A missing library tree was rejected.

Dynamic exceptions remain broken. Repeat the TEST_STATIC_UNWIND probe without
-static after building shared libgcc in GCC pass two. The full upstream suite
is pending. The C++ fixture exists solely to exercise the target C++ ABI.

### Phase 1h — C++ guest check

`make test-boot-libstdcxx test-boot-glibc KERNEL=/run/current-system/kernel`
passed under QEMU with host Linux 7.4. The C++ guest printed
`target vector size 3` and `stupid-linux: C++ init is PID 1`. Both guests
powered down. This test covers the dynamic C++ path without exceptions.
Temporary userspace and the native toolchain are still pending.

### Phase 1i — temporary shell and utilities

`make userspace JOBS=8` cross-built Bash 5.3 and Coreutils 9.7 from GNU
archives checked against the LFS 12.4 source list. The ncurses 6.5 release
archive matched the crosstool-NG SHA-256 digest. All three inputs have
pinned SHA-512 checksums. Host tic 6.6 generated the terminal database.
An initial build inherited host TERMINFO_DIRS. The regression check rejected
that tree. A clean rebuild with explicit target paths passed both staged and
installed tests, including loader resolution for ELF commands in bin and sbin.
These smoke tests cover a subset of temporary userspace. Other LFS utilities,
the native compiler and an installed root remain pending.

### Phase 1j — userspace boot

`make verify-sources test test-boot-userspace KERNEL=/run/current-system/kernel`
passed with host Linux 7.4 in QEMU. The guest printed `result: OK`,
`stupid-linux: Bash PID 1 and Coreutils pipeline passed` and
`reboot: Power down`. The external kernel and scripted PID 1 do not cover
the distribution kernel or OpenRC boot gates.

### Parallel stage scheduling

Independent utilities and pass-two builds take shared access to the existing
sysroot and exclusive access to their own output. Earlier stages retain the
exclusive bootstrap lock. `make test` passed, including a fixture that rejects
a duplicate writer and admits an unrelated layer under a shared lock.

### Phase 1k — Binutils pass two

Cross-built shared Binutils 2.45 with two jobs. The target assembler and
linker ran under Bubblewrap using target glibc. The linked ELF ran and
returned 42. `make test` passed. No host compiler was mounted in the test.

### Phase 1l — temporary build utilities

Pinned the twelve additional LFS 12.4 Chapter 6 utility archives with SHA-512
after matching them against the book's source list. Diffutils initially
stopped at a locale probe during cross configuration. Applied the book's
strcasecmp setting. The first assembled tree passed the isolated functional
tests after rebuilding Diffutils. No non-C locale coverage is claimed.
A clean `make utilities JOBS=3` and `make test` both passed unattended.

### Phase 1m — GCC pass two

GCC 15.2.0 built with four jobs against the cross sysroot. The isolated
target root compiled and executed C and C++ programs without mounting the
host compiler. A C++ thread returned 42 and the caller caught an exception
thrown from a separately built shared library. ELF inspection confirmed
libgcc_s.so.1 and libstdc++.so.6 dependencies. This resolves the exception
case for native GCC only. Pass one still uses its static bootstrap unwinder.

`make verify-sources bootstrap test` passed with the installed layers. A
negative test omitting the compiler layer failed with gcc unavailable.

The next gate is building the remaining native base in a disposable root.
The full upstream suites, release compiler, LTS kernel and OpenRC disk boot
remain pending.

### Phase 1n — isolated Gettext and Bison

On x86_64 NixOS, resolved Make, Bubblewrap, Python and Binutils from
the installed Nix tools. The initial shell lacked Make. The cached Phase
1m baseline passed source verification, bootstrap and tests. Reviewed the
LFS 12.4 errata and GNU signatures before pinning Gettext 0.26 and Bison
3.8.2. Built with six and four jobs respectively via
`bash bootstrap/lfs/native.sh gettext` and `bash bootstrap/lfs/native.sh bison`.

The isolated runner checked the target loader, resolved libraries and
dynamic search paths. Catalog extraction, merge, binary compilation and
malformed input rejection passed. Bison generated a C parser that accepted
42 and rejected 43. Corrupt input and missing prerequisites failed without
publishing an output. Bash syntax checks and ShellCheck passed.

`make verify-sources bootstrap test JOBS=4` passed. A second fresh output
directory reused the earlier target layers and source cache. Both tools
rebuilt with three jobs and passed staged and installed tests. This did
not rebuild the cross toolchain. Next are temporary Perl, Python and
Texinfo. Full upstream suites and the LTS kernel, OpenRC PID 1 and
ext4/Btrfs VM boot gates remain open.

### Phase 1n follow-up — Bash working directory

Perl exposed a cross-configure fallback in Bash 5.3. With PWD unset in
a nested directory on the /src bind mount, the shell could not determine
its working directory. The new native failure fixture reproduced this on
the old binary. Set `bash_cv_getcwd_malloc=yes` for target glibc and rebuilt
the Bash portion of userspace against the cached ncurses and cross tools.
The corrected binary passed the bind-mount fixture and `make -j2 test-bison`.
ShellCheck with `-x -P bootstrap/lfs` passed. Existing userspace caches
need rebuilding if the new test fails.

### Phase 1o — temporary interpreters and documentation tools

On x86_64 NixOS, built Perl 5.42.0 and Python 3.13.18 concurrently with
three jobs each after Bison, then Texinfo 7.2 with four jobs. Python was
updated within the book's minor series following security advisories.
See the README for pin review and omitted extensions. Perl's default
install created section-zero manuals outside usr. The new test rejects
that layout. Rebuilt Perl with six jobs after the Bash fix and reran
`make DESTDIR=/dest install.perl` from its retained objects into an empty
stage. No shell working-directory errors recurred.

`make verify-sources`, `make -j2 bootstrap JOBS=4`, `make -j2 test`, Bash
syntax checks and ShellCheck passed. Tested Perl XS and shared libperl
resolution, Python's isolated import paths, JSON and math, and a generated
Info manual read back by the target reader. These temporary builds omit
full upstream suites. Next is util-linux, then the final native base.

### Phase 1p — temporary util-linux

Verified util-linux 2.41.1 against the kernel.org digest, detached signature
and LFS source list. The initial five-job build installed some commands
outside usr and was rejected. Overrode bindir and sbindir at install time,
tested a fresh install from retained objects, then built from clean sources
with `JOBS=6 bash bootstrap/lfs/native.sh util-linux` on x86_64 NixOS.

`make verify-sources`, `make bootstrap JOBS=4`, `make test`, Bash syntax
checks and ShellCheck passed. In the disposable root, findmnt reported
proc and tmpfs, uuidgen generated a version 4 UUID, hexdump displayed
the fixture and no commands in bin or sbin carried setuid or setgid bits.
ELF checks covered these three tools and lsblk. No disk operations ran.
The stage excludes privileged installation, login tools and optional
components such as cramfs and sulogin. Full upstream suites remain pending.

Next are Man-pages, Iana-Etc and final native glibc. The temporary root
is not an installed system. The LTS kernel, OpenRC as PID 1, ext4 and
Btrfs boots, serial login and reboot remain unverified.
