#!/usr/bin/env python3
"""Sanity-check a TWRP recovery.img before it is published.

Usage: verify-recovery.py <recovery.img> <expected-kernel> <max-size-bytes>
"""
import io
import os
import struct
import sys
import tarfile

IMG, KERNEL, MAXSIZE = sys.argv[1], sys.argv[2], int(sys.argv[3])

data = open(IMG, "rb").read()
if data[:8] != b"ANDROID!":
    sys.exit("not an Android boot image (bad magic)")

(kernel_size, kernel_addr, ramdisk_size, ramdisk_addr, second_size,
 second_addr, tags_addr, page_size, header_version, os_version) = struct.unpack(
    "<10I", data[8:48])
if page_size not in (2048, 4096, 8192, 16384, 32768, 65536, 131072):
    sys.exit("suspicious page size %d" % page_size)

def pages(n):
    return (n + page_size - 1) // page_size if n else 0

expected_total = (1 + pages(kernel_size) + pages(ramdisk_size) + pages(second_size)) * page_size
print("page_size        : %d" % page_size)
print("kernel_size      : %d (%.2f MiB)" % (kernel_size, kernel_size / 1048576))
print("ramdisk_size     : %d (%.2f MiB)" % (ramdisk_size, ramdisk_size / 1048576))
print("second_size      : %d" % second_size)
print("header_version   : %d" % header_version)
print("image_size       : %d" % len(data))
print("expected size    : %d" % expected_total)
print("partition limit  : %d (%.2f MiB)" % (MAXSIZE, MAXSIZE / 1048576))

if len(data) != expected_total:
    sys.exit("image size does not match the boot image header layout")

kernel_off = page_size
ramdisk_off = kernel_off + pages(kernel_size) * page_size
kernel = data[kernel_off:kernel_off + kernel_size]
ramdisk = data[ramdisk_off:ramdisk_off + ramdisk_size]

ref = open(KERNEL, "rb").read()
if kernel != ref:
    sys.exit("kernel in image differs from %s" % KERNEL)
print("kernel           : matches %s" % KERNEL)

# TWRP 2.8.x ramdisk is gzip compressed
if ramdisk[:2] != b"\x1f\x8b":
    sys.exit("recovery ramdisk is not gzip compressed")
raw = io.BytesIO()
import gzip
raw.write(gzip.decompress(ramdisk))
raw.seek(0)

names = set()
try:
    with tarfile.open(fileobj=raw) as tf:
        for m in tf:
            names.add(m.name.lstrip("./"))
except tarfile.TarError as e:
    sys.exit("ramdisk is not a tar archive: %s" % e)

for required in ("init.rc", "sbin/recovery", "etc/recovery.fstab"):
    if required not in names:
        sys.exit("ramdisk is missing %s" % required)

print("ramdisk entries  : %d" % len(names))
print("init.rc          : present")
print("sbin/recovery    : present")
print("recovery.fstab   : present")
print("init.recovery.e510.rc: %s" %
      ("present" if "init.recovery.e510.rc" in names else "MISSING (usb may not work)"))

if len(data) > MAXSIZE:
    sys.exit("image (%d) exceeds the recovery partition (%d)" % (len(data), MAXSIZE))
print("OK: image fits in the recovery partition")
