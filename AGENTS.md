# AGENTS.md — Stupid Linux

## 1. Repository instructions

Read this file before modifying the repository.

More specific `AGENTS.md` files apply to their respective subtrees. Follow the most specific applicable instructions without violating repository-wide safety requirements.

Before starting work:

1. Inspect the repository structure and Git status.
2. Read relevant architecture documents, specifications, and project status.
3. Identify existing implementations, dependencies, and unfinished work.
4. Determine the current development milestone.
5. Establish measurable acceptance criteria for the task.

Do not assume that a documented, planned, or partially implemented feature is functional.

Keep this file aligned with the actual architecture and available tooling.

## 2. Project mission

Build Stupid Linux, an independent, lightweight, developer-oriented Linux distribution for experienced Linux users.

The distribution must prioritize:

- Reliability and predictable behavior.
- Lua-powered declarative system management.
- Native binary package management.
- Hardware compatibility.
- Developer experience.
- User freedom and customization.
- Practical minimalism.
- Maintainability and security.
- Comfortable daily use.

Target a compressed installation ISO below 500 MB without unnecessarily sacrificing hardware support or essential functionality.

Maintain a conventional Linux filesystem hierarchy and a desktop-neutral base.

Use LFS and BLFS as build references, not as permanent architectural restrictions.

Build the distribution from reviewed upstream sources using its own toolchain, package infrastructure, and system configuration.

Do not ship another distribution's binaries, package database, or package manager as the system foundation.

External package recipes may be adapted, reviewed, and rebuilt against the native toolchain.

Do not pursue extreme minimalism, mandatory source compilation, excessive package variants, or package quantity at the expense of reliability.

## 3. Architectural requirements

The intended system architecture consists of:

- Architecture: x86_64 initially.
- C library: glibc.
- Kernel: Linux LTS by default.
- Init: OpenRC with `openrc-init` as PID 1.
- Package manager: `pkg`.
- Declarative system manager: `sys`.
- Hardware management: `hwctl`.
- Configuration language: Lua.
- Filesystems: Btrfs and ext4.
- Boot: UEFI and legacy BIOS.
- Installation media: hybrid ISO with Ventoy compatibility.
- Desktop: user-selected.
- Repository: unified monorepo.
- Release model: tested rolling releases.

Preserve conventional Linux application compatibility.

Host build tools and target system components must remain separate.

Document any temporary host fixtures, bootstrap shortcuts, or externally supplied components used during early development.

Never mistake a bootstrap fixture for a completed native implementation.

## 4. Development order

Work in dependency order.

### Stage 1 — System foundation

- Reviewed and pinned upstream sources.
- Automated bootstrap.
- Native toolchain.
- glibc-based root filesystem.
- Linux LTS kernel.
- OpenRC integration.
- Initramfs and boot configuration.
- Observed boot in a disposable virtual machine.

Acceptance criteria:

- The guest boots successfully.
- `openrc-init` is PID 1.
- A functional shell is available.
- Required filesystems are mounted.
- Target binaries use the intended target libraries.
- The system does not depend on undocumented host files.

### Stage 2 — Package infrastructure

- Native package format.
- Package metadata.
- Package database.
- Dependency resolution.
- Package installation and removal.
- Isolated package builder.
- Lua package recipes.
- Signed repositories.
- Transaction journaling and recovery.
- External recipe adaptation.

Acceptance criteria:

- Native packages can be built, signed, installed, verified, upgraded, and removed.
- Invalid signatures and corrupted packages are rejected.
- Dependency conflicts are reported correctly.
- Interrupted transactions have a documented and tested recovery path.

### Stage 3 — Declarative management

- Restricted Lua runtime.
- Configuration schemas.
- Modules and imports.
- Configuration merging.
- Desired-state evaluation.
- Execution planning.
- Declarative packages, services, users, and configuration files.
- System generations.
- Lockfiles.
- Drift detection.
- Rollback and recovery.

Acceptance criteria:

- A Lua configuration produces a validated execution plan.
- Applying an unchanged configuration produces no unnecessary mutations.
- Invalid configurations fail before system mutation.
- Manual package roots and locally edited files are preserved according to documented ownership rules.
- Recovery guarantees are tested and accurately documented.

### Stage 4 — Installation media

- Bootable hybrid ISO.
- Terminal installer.
- Guided and manual partitioning.
- Filesystem creation.
- Disk encryption.
- Bootloader installation.
- Declarative unattended installation.
- Recovery environment.
- Ventoy compatibility.

Acceptance criteria:

- Separate BIOS and UEFI boot tests pass.
- Installation succeeds on disposable VM disks.
- The installed system boots independently.
- ISO size is measured in bytes.
- Ventoy compatibility is independently verified.

### Stage 5 — Daily usability

- Networking.
- Firmware.
- Graphics.
- Audio.
- Bluetooth.
- Desktop environments.
- Power management.
- Hardware detection.
- Driver management.

Acceptance criteria:

- Supported functionality passes integration tests.
- Hardware compatibility claims are backed by appropriate evidence.
- Physical hardware results are distinguished from VM results.

### Stage 6 — Developer experience

- Declarative `dev.lua` environments.
- Isolated dependencies.
- Toolchain selection.
- Project lockfiles.
- Development shells.
- Project commands.
- Shared package caches.

Acceptance criteria:

- A project environment can be recreated from its configuration and lockfile.
- Project dependencies do not unexpectedly modify the host system.
- Multiple supported toolchain versions can coexist.

### Stage 7 — Release readiness

- Security auditing.
- Automated package maintenance.
- Repository promotion.
- Regression testing.
- Release automation.
- Documentation.
- Recovery procedures.
- Hardware verification.

Do not advance a dependent feature based solely on an unverified prerequisite.

Independent work may proceed in parallel when component boundaries are established.

## 5. Agent autonomy and execution

Act as an implementation engineer, not merely a code generator.

For implementation tasks:

1. Investigate the existing system.
2. Identify the smallest coherent implementation.
3. Implement the working path.
4. Execute relevant tests.
5. Inspect failures and diagnose their causes.
6. Correct implementation defects.
7. Re-run verification.
8. Review the resulting changes.
9. Update documentation and project status.
10. Commit verified work.

Do not stop after generating code when verification is reasonably possible.

Do not return only a proposed plan when implementation was requested.

Continue through routine