#!/bin/bash
# Diagnostic: the E510 recovery partition is 5 MiB (0x00500000) but TWRP 2.8.1
# plus the 3.1 MiB kernel does not fit. This script prints where the ramdisk
# space goes and measures how much each removable component would save.
#
# If one of the (progressively smaller) variants fits, it is packaged as
# out/target/product/e510/recovery.img so the rest of the pipeline can verify
# and upload it; the script then exits 0. Otherwise it exits 1 and the build
# step fails, but the size report above still tells us what to trim.
set -o pipefail

HOSTBIN=out/host/linux-x86/bin
ROOT=out/target/product/e510/recovery/root
KERNEL=device/lge/e510/kernel
CMDLINE="mem=471M console=ttyMSM2,115200n8 androidboot.hardware=e510"
# assert-max-file-size allows this much for a 5 MiB partition (NAND spare area).
LIMIT=5136384

TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT

echo "===== ramdisk top level ====="
du -sh "$ROOT"/* 2>/dev/null

echo "===== largest files in ramdisk ====="
du -ab "$ROOT" 2>/dev/null | sort -rn | head -40 | sed "s|$ROOT/||"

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
  local p
  cp -a "$variant" "$dir"
  for p in "$@"; do
    rm -rf "$dir"/$p
  done
  variant=$dir
  "$HOSTBIN/mkbootfs" "$dir" 2>/dev/null | gzip -9 -n > "$TEST/$name.gz"
  local rd img status
  rd=$(stat -c %s "$TEST/$name.gz")
  img=$(image_size "$TEST/$name.gz")
  if [ "$img" -le "$LIMIT" ]; then status="FITS"; else status="too big"; fi
  printf '%-12s ramdisk_gz=%8d image=%8d  %s\n' "$name" "$rd" "$img" "$status"
  if [ "$img" -le "$LIMIT" ] && [ -z "$WINNER" ]; then
    WINNER=$name
  fi
}

echo "===== variant sizes (each row includes all rows above it) ====="
step baseline
step no-parted     sbin/parted
step no-fs-tools   sbin/dosfsck sbin/dosfslabel sbin/mkdosfs sbin/e2fsck \
                   sbin/mke2fs sbin/tune2fs etc/mke2fs.conf lib/libext2_*.so
step no-ttf        lib/libft2.so res/fonts
step no-busybox    sbin/busybox

echo "limit=$LIMIT"

if [ -n "$WINNER" ]; then
  echo "variant '$WINNER' fits; packaging recovery.img"
  cp "$TEST/$WINNER.gz" "$TEST/ramdisk.gz"
  "$HOSTBIN/mkbootimg" --kernel "$KERNEL" --ramdisk "$TEST/ramdisk.gz" \
    --base 0x12800000 --pagesize 2048 --cmdline "$CMDLINE" \
    -o out/target/product/e510/recovery.img
  ls -l out/target/product/e510/recovery.img
  exit 0
fi

echo "error: no variant fits; the kernel has to shrink"
exit 1
