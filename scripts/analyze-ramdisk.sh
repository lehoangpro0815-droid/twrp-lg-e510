#!/bin/bash
# Fallback diagnostic for when recovery.img does not fit in the 5 MiB
# recovery partition. It reports where the ramdisk space goes, and measures
# how much each removable component would save, using both gzip and LZMA.
#
# If a variant fits it is packaged as out/target/product/e510/recovery.img
# (the kernel is built with CONFIG_RD_LZMA, so the ramdisk is LZMA compressed)
# and the script exits 0. Otherwise it exits 1 after printing the report.
set -o pipefail

HOSTBIN=out/host/linux-x86/bin
ROOT=out/target/product/e510/recovery/root
CMDLINE="mem=471M console=ttyMSM2,115200n8 androidboot.hardware=e510"
# assert-max-file-size allows this much for a 5 MiB partition (NAND spare area).
LIMIT=5136384

if [ -f out/target/product/e510/kernel ]; then
  KERNEL=out/target/product/e510/kernel
else
  KERNEL=device/lge/e510/kernel
fi

if [ ! -d "$ROOT" ]; then
  echo "no recovery ramdisk was produced; this is not a size problem"
  exit 1
fi

TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT

echo "===== ramdisk top level ====="
du -sh "$ROOT"/* 2>/dev/null

echo "===== largest files in ramdisk ====="
du -ab "$ROOT" 2>/dev/null | sort -rn | head -40 | sed "s|$ROOT/||"

lzma_ramdisk() { xz --format=lzma -6e -c "$1"; }

image_size() { # $1 = compressed ramdisk
  "$HOSTBIN/mkbootimg" --kernel "$KERNEL" --ramdisk "$1" \
    --base 0x12800000 --pagesize 2048 --cmdline "$CMDLINE" \
    -o "$TEST/probe.img" >/dev/null 2>&1
  stat -c %s "$TEST/probe.img"
}

variant=$TEST/v0
cp -a "$ROOT" "$variant"

# step <name> <paths to delete...>; each step builds on the previous one.
step() {
  local name=$1
  shift
  local dir=$TEST/$name
  local p rd gz img status
  cp -a "$variant" "$dir"
  for p in "$@"; do
    rm -rf "$dir"/$p
  done
  variant=$dir
  "$HOSTBIN/mkbootfs" "$dir" 2>/dev/null > "$TEST/$name.cpio"
  gz=$(gzip -9 -n -c "$TEST/$name.cpio" | wc -c)
  lzma_ramdisk "$TEST/$name.cpio" > "$TEST/$name.lzma"
  rd=$(stat -c %s "$TEST/$name.lzma")
  img=$(image_size "$TEST/$name.lzma")
  if [ "$img" -le "$LIMIT" ]; then status="FITS"; else status="too big"; fi
  printf '%-12s gz=%8d lzma=%8d image=%8d  %s\n' "$name" "$gz" "$rd" "$img" "$status"
  if [ "$img" -le "$LIMIT" ] && [ -z "$WINNER" ]; then
    WINNER=$name
  fi
}

echo "===== variant sizes (each row includes all rows above it) ====="
echo "kernel: $(stat -c %s "$KERNEL") bytes (limit $LIMIT)"
step baseline
step no-parted     sbin/parted
step no-fs-tools   sbin/dosfsck sbin/dosfslabel sbin/mkdosfs sbin/e2fsck \
                   sbin/mke2fs sbin/tune2fs etc/mke2fs.conf lib/libext2_*.so
step no-ttf        lib/libft2.so res/fonts
step no-busybox    sbin/busybox

if [ -n "$WINNER" ]; then
  echo "variant '$WINNER' fits; packaging recovery.img"
  "$HOSTBIN/mkbootimg" --kernel "$KERNEL" --ramdisk "$TEST/$WINNER.lzma" \
    --base 0x12800000 --pagesize 2048 --cmdline "$CMDLINE" \
    -o out/target/product/e510/recovery.img
  ls -l out/target/product/e510/recovery.img
  exit 0
fi

echo "error: no variant fits; the kernel has to shrink"
exit 1
