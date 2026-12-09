#!/usr/bin/env python3
"""Sanity-check a TWRP recovery.img before it is published.

Usage: verify-recovery.py <recovery.img> <expected-kernel> <max-size-bytes>
"""
import gzip
import io
import struct
import sys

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


expected_total = (1 + pages(kernel_size) + pages(ramdisk_size) +
                  pages(second_size)) * page_size
print("page_size        : %d" % page_size)
print("kernel_size      : %d (%.2f MiB)" % (kernel_size, kernel_size / 1048576))
print("ramdisk_size     : %d (%.2f MiB)" % (ramdisk_size, ramdisk_size / 1048576))
print("second_size      : %d" % second_size)
print("header_version   : %d" % header_version)
print("image_size       : %d (%.2f MiB)" % (len(data), len(data) / 1048576))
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

if ramdisk[:2] != b"\x1f\x8b":
    sys.exit("recovery ramdisk is not gzip compressed")
raw = io.BytesIO(gzip.decompress(ramdisk))

# mkbootfs writes a "newc" cpio archive
names = set()
offset = 0
blob = raw.getvalue()
while True:
    if blob[offset:offset + 6] not in (b"070701", b"070702"):
        sys.exit("bad cpio magic at offset %d" % offset)
    hdr = blob[offset + 6:offset + 110]
    fields = [int(hdr[i:i + 8], 16) for i in range(0, 104, 8)]
    filesize, namesize = fields[6], fields[11]
    name_start = offset + 110
    name = blob[name_start:name_start + namesize - 1].decode("utf-8", "replace")
    offset = name_start + namesize
    offset = (offset + 3) & ~3
    offset += (filesize + 3) & ~3
    if name == "TRAILER!!!":
        break
    names.add(name.lstrip("./"))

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
