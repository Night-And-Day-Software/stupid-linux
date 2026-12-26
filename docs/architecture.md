# Architecture decisions and initial contracts

These are design decisions for implementation and testing. Version 1 formats
are proposals until producer and consumer fixtures pass together.

## Boot and trust boundaries

Use [LFS 12.4](https://www.linuxfromscratch.org/lfs/view/12.4/) for the
initial toolchain sequence. Review errata and security advisories before
promoting any version. Track BLFS dependencies individually. A host compiler
builds temporary cross tools for x86_64-lfs-linux-gnu in a private sysroot.
Build GCC, Linux headers, glibc, libstdc++ and temporary utilities in order.
Rebuild native tools inside the target and reject host paths in target ELF
interpreters, dependencies and search paths. Only the native stage can supply
release packages. Keep target triples explicit for future AArch64 builds.

GRUB loads an LTS kernel and initramfs. Early userspace mounts the chosen
ext4 or Btrfs root, unlocking LUKS2 when configured, then switches root to
/sbin/openrc-init. Use standalone udev for devices and NetworkManager for
networking. PipeWire and WirePlumber belong to user sessions. Install Wayland
or X11 stacks through selected desktop profiles. Keep mainline kernels opt-in.

The 500,000,000-byte goal applies to the compressed hybrid installation ISO.
Measure the offline base, installer, recovery tools and firmware together.
If additional firmware exceeds budget, measure and publish a companion image
with a device coverage list. Never silently drop required drivers for size.

## Repository and package protocol v1

Use TUF metadata via a maintained Rust client such as tough, subject to an
offline expiry and key rotation trial. Ship a trusted root out of band. Fetch
timestamp, snapshot and delegated targets over HTTPS or from a local directory.
Reject expiry, version regression and inconsistent snapshots. Delegate core,
extra, desktop, devel, nonfree, community and testing separately. Promote
immutable digests through reviewed snapshots. Require explicit nonfree and
testing selection. A signed offline snapshot needs a documented validity window.

Each channel publishes a TUF-authenticated index-v1.json per architecture.
Entries contain name, semver version, positive integer release, arch, provides,
requires, conflicts, replaces, digest, compressed size and signing key ID.
Preserve original upstream versions separately when normalization is necessary.
Constraints use semver ranges, pins select exact version and release. Filter
by architecture, pins and trust first, then prefer higher configured priority,
version and release. Break ties by repository name. Resolve virtual providers
and conflicts jointly, backtracking on failure. Never remove a manual root
without showing the proposed replacement and getting approval.

A package is a single Zstandard tar with manifest.json first and payload/
entries. The manifest repeats identity and dependencies and adds schema version,
license, source and build digests, and a sorted file list with type, mode,
owner, group, link target or SHA-256 and configuration flag. Split outputs have
separate manifests and signatures. Verify a detached Ed25519 signature over
the exact compressed bytes and the index digest before decompression. Evaluate
ed25519-dalek, tar and zstd with malformed fixtures. Bound expansion and entry
counts. Reject undeclared paths, duplicates, traversal, device nodes and
symlink ancestors. Use directory-relative operations anchored beneath the root.

pkg-core owns the shared cache, SQLite ledger (rusqlite), file owners, dependency
edges and install reasons. Parallel fetches write private temporary files then
publish verified objects by digest. Serialize mutations. Persist intent and
backups before writes, fsync files and directories, commit the ledger, then
mark completion. Replay or restore on restart. SQLite alone cannot roll back
filesystem writes. Three-way merge edited configuration against the old package
copy, keeping local content and staging conflicts for review.

pkg-builder evaluates reviewed recipes with verified inputs inside a disposable
offline build root. Trial bubblewrap with read-only tools and sources and
writable scratch and output only. Fail closed if isolation is unavailable.
Untrusted community builds require separate workers. Importers translate data
for review and never execute foreign scripts. Keep signing outside workers.

## Lua contract v1

Evaluate text-only Lua 5.4 via mlua with memory and instruction budgets, no
host I/O, process, debug, native modules, clock or randomness. Accept only
acyclic data tables with string keys or dense arrays and scalar leaves.
Reject unknown fields and wrong types before planning. Resolve imports relative
to the importing file beneath the profile root. Reject cycles and escapes.
Merge defaults, imports left to right, local values, then explicit machine
overrides. Maps merge recursively, scalars replace, package and group lists
union in declaration order. An explicit empty list resets inherited entries.
Report provenance and conflicting resource owners in the plan.

| Field | Type and default |
| --- | --- |
| imports, packages | string lists, empty |
| system | hostname, timezone and locale strings, unmanaged when absent |
| boot | kernel and loader strings, linux-lts and grub |
| networking | enable and firewall booleans default false, manager defaults NetworkManager |
| desktop | enable defaults false, environment required when enabled |
| services | name to record with required enable boolean, empty map |
| users | name to uid, primary group, supplementary groups and shell, empty map |
| groups | name to gid record, empty map |
| hardware | firmware, microcode and auto_drivers booleans default false |

sys-core compares desired resources, last applied ownership and observed state.
Unspecified resources stay unmanaged unless previously owned. Show removals and
drift before applying. pkg tracks manual and declarative reasons independently.
Lock module digests, schema, architecture, repository snapshots and package
digests. Record service links, managed file hashes and boot artifacts per
generation. Btrfs snapshots cover only listed subvolumes. Preserve matching
kernel and initramfs entries separately. ext4 recovery restores journaled files
and package state only. Neither path promises global atomicity or identical
builds. dev.lua adds environment and scripts string maps to a package list.
Use locked project roots with a shared immutable cache. Execute scripts only
on explicit request inside the project environment.

## Repository layout

Create directories with their first working component. bootstrap/ owns source
locks and stages, kernel/, initramfs/, rootfs/ and iso/ own image inputs.
crates/ hosts the Cargo workspace members defined in AGENTS.md. native/ holds
Zig and any justified C glue. packages/ mirrors the seven channels. modules/
and profiles/ contain Lua. importers/, scripts/, infrastructure/ and .github/
own automation. tests/ covers cross-component behavior. docs/ records evidence.
