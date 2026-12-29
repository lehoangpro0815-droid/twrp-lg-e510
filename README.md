fail

# TWRP 2.8.1 for the LG E510 (univa)

Builds a TWRP 2.8.1 recovery image for the LG Optimus Hub (E510) on top of the
androidarmv6 CM 11.0 tree, inside `ubuntu:14.04` (the 2014 toolchain the tree
expects).

* `device/lge/e510` – device tree (`RECOVERY_VARIANT := twrp`, kernel built
  from source, LZMA-compressed kernel and ramdisk so the image fits the 5 MiB
  recovery partition).
* `patches/0001-recovery-lzma-ramdisk.patch` – switches the recovery ramdisk
  compression from gzip to LZMA in `build/core/Makefile`.
* `manifests/local.xml` – removes upstream projects that no longer exist and
  pins the 2.6.35 kernel source.
* `.github/workflows/build-twrp-e510.yml` – CI build; uploads `recovery.img`,
  checksums and a `BUILDINFO.txt` with the exact kernel commit/defconfig.

## Status

The image builds and flashes correctly, but currently bootloops at the LG logo
on the device.  The CM 12 work in `cm12-lg-e510` is the current focus.

## Licensing

Kernel and other GPL components are built from source; see
[GPL-COMPLIANCE.md](GPL-COMPLIANCE.md) for the exact repositories, commits and
changes.
