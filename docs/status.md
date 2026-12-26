# Delivery gates

No release has been qualified. Each gate requires recorded results.

| Phase | Acceptance evidence | State |
| --- | --- | --- |
| 1 Foundation | Clean source build, native compiler builds and runs a glibc program, no host runtime paths, QEMU serial login on ext4 and Btrfs with openrc-init PID 1, clean reboot | Design recorded |
| 2 Packages | Offline isolated rebuild, signed local and remote round trips, solver conflict fixtures, rejected tampering, interrupted upgrades restored at each journal boundary | Pending |
| 3 System | Schema and import failure tests, idempotent second apply, drift detection, manual roots preserved, boot recovery and ext4 file restore drills | Pending |
| 4 Install | Measured hybrid ISO, BIOS and UEFI QEMU offline install and reboot, guided and manual paths, cancellation leaves disk unchanged, LUKS2 and Ventoy checks | Pending |
| 5 Hardware | Publish model, kernel, firmware and results for physical GPU, network, audio, storage, power, USB and display tests separately from VM data | Pending |
| 6 Development | Two conflicting compiler versions coexist, locked offline rebuild runs project tests, host state unchanged, editor schema fixtures pass | Pending |
| 7 Release | Signed SBOM, license review, vulnerability audit, staged upgrade and rollback from prior snapshot, benchmark comparisons, security update and key rotation drills | Pending |

Record source revisions, commands, environment and failures with each milestone.
No package may leave testing without verified inputs, isolated build logs,
dependency closure, package tests and install, upgrade and removal checks.
