# GPL compliance (TWRP recovery image)

This repository builds `recovery.img` for the LG Optimus Hub (E510 / `univa`).
The image contains a Linux kernel licensed under GPL-2.0, the TWRP recovery
(Apache-2.0 / GPL-2.0 components) and an initramfs.  This file identifies the
corresponding source and the exact modifications made by CI.

## Kernel source

| Item | Value |
|------|-------|
| Repository | https://github.com/lgics/lge-kernel-msm7x27 |
| Branch | `jellybean` |
| Local path in build tree | `kernel/lge/msm7x27` |
| Version | Linux 2.6.35 (LG msm7x27) |
| Defconfig | `arch/arm/configs/cyanogenmod_e510_defconfig` |

The kernel is built from that branch **with three defconfig changes** made by
the workflow (no source files are patched):

```sh
sed -i 's/^CONFIG_KERNEL_XZ=y$/# CONFIG_KERNEL_XZ is not set/' "$DEFCONFIG"
sed -i 's/^# CONFIG_KERNEL_LZMA is not set$/CONFIG_KERNEL_LZMA=y/' "$DEFCONFIG"
sed -i 's/^# CONFIG_RD_LZMA is not set$/CONFIG_RD_LZMA=y/' "$DEFCONFIG"
```

These switch the kernel image and initramfs compression from XZ to LZMA.  XZ
was tried and bootlooped on the device; LZMA is native to this kernel and
small enough to fit the 5 MiB recovery partition.

### Exact commit and defconfig

Every CI run publishes a `BUILDINFO.txt` next to `recovery.img` with:

```
kernel_repo=...
kernel_branch=jellybean
kernel_commit=<full 40-character SHA-1>
kernel_defconfig=arch/arm/configs/cyanogenmod_e510_defconfig
kernel_defconfig_sha256=<sha256 of the modified defconfig>
device_tree_commit=<commit of this repository>
```

and a `kernel-defconfig.patch` containing the exact defconfig diff
(`git diff` in the kernel tree) plus the final
`cyanogenmod_e510_defconfig`.

Reproduce with:

```sh
git clone https://github.com/lgics/lge-kernel-msm7x27
cd lge-kernel-msm7x27
git checkout <kernel_commit from BUILDINFO.txt>
git apply <kernel-defconfig.patch from BUILDINFO.txt>   # or run the three sed lines
make ARCH=arm cyanogenmod_e510_defconfig
make ARCH=arm CROSS_COMPILE=arm-eabi- -j4 zImage
```

## Recovery sources

* CM 11.0 manifest: https://github.com/androidarmv6/android (`cm-11.0`)
* Local manifest: `manifests/local.xml` in this repository
* TWRP 2.8.1: `bootable/recovery-twrp` from the same manifest
* Build helper: `scripts/build-in-container.sh`
* Ramdisk compression change: `patches/0001-recovery-lzma-ramdisk.patch`
  applied to `build/core/Makefile` (uses `lzma_alone` instead of gzip for the
  recovery initramfs; the exact patch is committed here, not hidden)

## Notes

* The E510 device tree in `device/lge/e510` (this repository) selects
  `RECOVERY_VARIANT := twrp`, builds the kernel from source and sets the
  partition sizes.
* No prebuilt kernel binary is distributed: `TARGET_PREBUILT_KERNEL` is not
  used, the kernel is always rebuilt from the source URL above.
* `flash_image`/`dump_image` used to install the image are part of
  ClockworkMod recovery (`android_bootable_recovery`, GPL/BSD) and are not
  redistributed in this repository.
