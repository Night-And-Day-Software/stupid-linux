# Next agent prompt — Phase 1 native base

Continue Stupid Linux from the verified temporary native toolchain. Implement
the next working milestone, test it, and commit and push each substantial
change. Prioritize fast feedback by reusing verified artifacts and running
independent work in parallel within the host's memory budget.

## Establish the baseline

Read [AGENTS.md](../AGENTS.md), [the README](../README.md),
[architecture](architecture.md), [status](status.md) and any subtree guidance.
Inspect Git status and preserve unrelated edits. Check whether later commits
have already advanced this handoff. At code revision `883b524`, Phase 1m
passed. GCC 15.2.0 pass two built and ran C and threaded C++ programs inside
Bubblewrap, including an exception crossing a shared library boundary.
Pass one still has a static unwinder limitation. Earlier QEMU boots used a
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

## Build the first native base layer

1. Inspect [the target root runner](../tests/target-root.sh) and
   [the native compiler test](../tests/gcc-pass2.sh). Preserve the tested
   overlay order and keep the cross compiler and host tools outside the root.
2. Add a repeatable, unprivileged build path for a disposable x86_64 root.
   Keep input layers read-only. Give builds private writable source, scratch
   and installation directories. Separate verified source fetching from
   offline compilation. Keep generated files under ignored build paths.
3. Use LFS 12.4 Chapter 7 as a dependency reference. Establish the required
   directories, account files and conventional links. Start with one useful
   native package such as Gettext's temporary tools, then proceed through
   Bison, Perl, Python and Texinfo as dependencies and tests permit. Review
   sources, checksums, licenses and errata before adding pins. Document any
   deviations. Keep OpenRC as the intended init.
4. Expose working build and test targets in the root Makefile. Use Bash or
   Python for build orchestration and retain upstream implementations.
   Avoid host disk changes, privileged mounts and host installation.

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
