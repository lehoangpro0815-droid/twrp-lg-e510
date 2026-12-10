#!/usr/bin/env python3
"""Sanity-check a TWRP recovery.img before it is published.

Usage: verify-recovery.py <recovery.img> <max-size-bytes>
"""
import gzip
import lzma
import struct
import sys

IMG, MAXSIZE = sys.argv[1], int(sys.argv[2])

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

if struct.unpack_from("<I", kernel, 0x24)[0] != 0x016f2818:
    sys.exit("kernel is not an ARM zImage (bad magic at 0x24)")
print("kernel           : ARM zImage")
xz_at = kernel.find(b"\xfd7zXZ\x00")
gz_at = kernel.find(b"\x1f\x8b\x08")
lzma_at = kernel.find(b"\x5d\x00\x00", 0x1000)
if xz_at > 0 and (gz_at < 0 or xz_at < gz_at):
    print("kernel compress  : xz")
elif gz_at > 0:
    print("kernel compress  : gzip")
elif lzma_at > 0:
    print("kernel compress  : lzma")
else:
    print("kernel compress  : unknown")

if ramdisk[:2] == b"\x1f\x8b":
    print("ramdisk compress : gzip")
    blob = gzip.decompress(ramdisk)
elif ramdisk[:6] == b"\xfd7zXZ\x00":
    print("ramdisk compress : xz")
    blob = lzma.decompress(ramdisk)
elif ramdisk[:1] == b"\x5d":
    print("ramdisk compress : lzma")
    blob = lzma.decompress(ramdisk, format=lzma.FORMAT_ALONE)
else:
    sys.exit("unknown recovery ramdisk compression")

# mkbootfs writes a "newc" cpio archive
names = set()
offset = 0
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
