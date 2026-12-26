# Next agent prompt — Phase 1 native base

Continue Stupid Linux from the verified temporary native toolchain. Implement
the next working milestone, test it, and commit and push each substantial
change. Prioritize fast feedback by reusing verified artifacts and running
independent work in parallel within the host's memory budget.

## Establish the baseline

Read [AGENTS.md](../AGENTS.md), [the README](../README.md),
[architecture](architecture.md), [status](status.md) and any subtree guidance.
Inspect Git status and preserve unrelated edits. Check whether later commits
have already advanced this handoff. Phase 1p extends the temporary
native toolchain through util-linux. The native builds use private source
and installation directories inside Bubblewrap. The input layers are
read-only. The cross stages still run on the host. Earlier QEMU boots used a
host kernel and test PID 1. The distribution kernel and OpenRC remain pending.

Check the host prerequisites in the README. The previous host was NixOS.
Resolve tools through the current environment without hardcoding store paths.
Run these commands from the repository root and diagnose failures before
depending on the outputs.

```sh
git status -sb
git log -5 --oneline
make verify-sources
make bootstrap JOBS=4
make test
```

## Start the final native base

1. Inspect [the target root runner](../tests/target-root.sh), the
   [native layers](../bootstrap/lfs/native-layers.sh) and
   [stage driver](../bootstrap/lfs/native.sh). Preserve the tested overlay
   order. Keep cross tools outside the guest. Never modify temporary layers
   in place or install into the host.
2. Use LFS 12.4 Chapter 8 as a dependency reference. Start with native
   Man-pages and Iana-Etc, then glibc. Check the current errata, security
   advisories, licenses and upstream signatures before pinning. Keep
   fetching separate from offline compilation.
3. The current runner overlays usr only and synthesizes etc. Implement and
   test the narrow support for target etc data needed by Iana-Etc before
   depending on it. Preserve generated account and mount files. Verify
   service and protocol lookups in the isolated root.
4. Stage final glibc separately. Check the loader and headers together,
   compile and run probes with the assembled native compiler, and retest
   earlier native commands against the new runtime. Document temporary
   test prerequisites and any missing upstream suite coverage. Keep OpenRC
   as the intended init.

## Evidence required

- Build and run a real native utility inside the isolated root. Exercise its
  output with a functional test. Verify ELF interpreter, library resolution
  and search paths without host runtime dependencies.
- Prove that missing prerequisites or corrupt inputs fail without publishing
  a partial layer. Repeat from a fresh output directory and run `make test`.
- Update the README and status log with commands, results, remaining gaps and
  the next dependency. Keep the LTS kernel, OpenRC PID 1 and ext4/Btrfs boot
  gates open until guest evidence exists.
- Review each staged diff, run `git diff --cached --check`, commit, push to
  the configured upstream and compare the remote branch SHA with local HEAD.
  Report verified commits and any blockers.
