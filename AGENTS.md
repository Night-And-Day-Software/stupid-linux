# Working on stupid linux

Read this file before changing the repository. More specific instructions in a
subdirectory apply to that subtree. Keep this guide aligned with actual tools.

## Mission and order of work

Build an independent x86_64 distribution from reviewed upstream sources using
LFS and BLFS as build references. Keep a conventional Linux filesystem and a
desktop-neutral base. Do not ship another distribution's binaries, package
database or package manager as the foundation. Host build tools are separate
from the target. Document any host fixtures used in early boot tests.

Work in dependency order. First prove the toolchain, glibc root, LTS kernel and
OpenRC boot with openrc-init as PID 1. Then develop signed packages, declarative
management, installation media, hardware support, development environments and
release automation. Test each layer before relying on it. Implement a narrow
working path before expanding the interface. Never add success-only stubs.

## Languages and ownership

| Language | Use it for | Boundaries |
| --- | --- | --- |
| Rust | pkg, resolver, builder, repository tools, transactions, recovery, sys, Lua host and terminal installer | Use a root Cargo workspace. Keep CLI parsing separate from reusable libraries. Propagate contextual errors. Justify unsafe code and document its invariants. |
| Zig | hwctl, hardware probes, small native utilities and low-level integrations | Use Zig's build system, explicit allocators and deterministic cleanup. Keep detection read-only and separate from installation. |
| C | Necessary kernel or library ABI glue | Prefer maintained upstream interfaces. Document why Rust or Zig cannot directly handle the boundary. Keep ownership and lifetimes explicit. |
| Lua | System modules, machine and installation profiles, recipes, dev.lua and controlled hooks | Return typed data for configuration. Expose only approved capabilities. Build callbacks run only in isolated builders. Never execute recipes during metadata inspection. |
| POSIX shell or Bash | Bootstrap stages, build orchestration, init scripts, ISO creation and test launchers | Declare the interpreter, quote paths and check failures. Use Bash explicitly for Bash features. Avoid embedding runtime policy in scripts. |
| Python 3 | Importers, source and repository automation, integration tests, CI and release tooling | Prefer the standard library. Keep Python out of the required first-party runtime. Treat imported recipes as untrusted data. |

Use Make for the root build interface. Use Markdown for documentation and
versioned data formats for interchange. Record a technical justification before
adding another implementation language or runtime dependency. These boundaries
apply to first-party code. Preserve reliable upstream implementations.

## Safety and correctness

- Build as an unprivileged user in a dedicated output tree. Never target the
  host root, modify its bootloader, mount host disks or install into host paths
  during a normal build or test. Use disposable VM disks for installer tests.
  Require explicit confirmation naming the target before destructive operations.
- Pin sources, verify strong checksums before extraction and review provenance
  independently when updating pins. Reject unsafe archive paths and links.
  Keep signing keys outside the checkout. Fail closed on invalid metadata.
- Separate fetching from isolated offline builds. Record dependencies, licenses,
  tests and provenance. Promote through testing only after verification.
- Restrict Lua capabilities and resource use. Validate the full plan before
  mutation. Preserve manual package roots and locally edited configuration.
  Journal changes and test interruption and recovery. Distinguish Btrfs snapshot
  coverage from file-level recovery on ext4.
- Keep generated artifacts, caches, toolchains, VM disks, logs and secrets out
  of Git. Never commit host identifiers or unredacted hardware reports.

## Verification and delivery

1. Inspect Git status and relevant docs before editing. Preserve unrelated work.
2. Document interface changes, trade-offs and measurable acceptance tests.
   Update the README when a build command becomes usable. Do not advertise
   planned targets as working commands.
3. Run affected tests, including failure cases. Use make test once available.
   For Rust run formatting, Clippy and workspace tests. For Zig run formatting
   checks and build tests. Check scripts with their declared interpreter.
4. Record commands, outcomes, missing prerequisites and unverified scope in the
   project status log. Boot claims require observed guest output. ISO claims
   require measured bytes and separate BIOS and UEFI boots. Record physical
   hardware evidence separately from VM results and inferred driver support.
5. Review the staged diff and run git diff --cached --check. Commit each
   substantial coherent change and push to the configured upstream. Verify the
   remote commit. Never force-push or discard someone else's changes. If a push
   fails, retain the commit and report the failure.
