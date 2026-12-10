#!/bin/bash
# Runs inside an ubuntu:14.04 container (see .github/workflows/build-twrp-e510.yml).
# The CM11 (2014) tree needs gcc 4.8 + openjdk-7, which are not available on
# modern Ubuntu runners, hence the old container.
set -exo pipefail

export DEBIAN_FRONTEND=noninteractive
export LC_ALL=C

# archive.ubuntu.com still carries the trusty pockets; old-releases.ubuntu.com
# no longer does, so do not switch this to old-releases. Signatures are skipped
# (trusted=yes) because the 14.04 image ships a very old apt keyring.
cat > /etc/apt/sources.list <<'SOURCES'
deb [trusted=yes] http://archive.ubuntu.com/ubuntu trusty main universe restricted multiverse
deb [trusted=yes] http://archive.ubuntu.com/ubuntu trusty-updates main universe restricted multiverse
deb [trusted=yes] http://archive.ubuntu.com/ubuntu trusty-security main universe restricted multiverse
SOURCES

apt-get -o Acquire::Check-Valid-Until=false -o Acquire::Retries=3 update
apt-get install -y --no-install-recommends \
  bison build-essential curl flex g++-4.8 g++-4.8-multilib g++-multilib \
  gcc-4.8 gcc-4.8-multilib gcc-multilib git-core gnupg gperf \
  lib32ncurses5-dev lib32readline-gplv2-dev lib32z1-dev libc6-dev-i386 \
  libesd0-dev libncurses5-dev libsdl1.2-dev libssl-dev libwxgtk2.8-dev \
  libxml2-utils lzop openjdk-7-jdk pngcrush python schedtool squashfs-tools \
  unzip xsltproc xz-utils zip zlib1g-dev

export JAVA_HOME=/usr/lib/jvm/java-7-openjdk-amd64
export PATH="$JAVA_HOME/bin:$PATH"
export ANDROID_JAVA_HOME="$JAVA_HOME"

java -version
gcc --version | head -n 1
make --version | head -n 1

# The 2.6.35 kernel Makefile calls "lzma" to compress the kernel image.
# xz-utils in 14.04 ships the lzma wrapper; create it if this image lacks it.
if ! command -v lzma >/dev/null 2>&1; then
  ln -s /usr/bin/xz /usr/bin/lzma
fi
lzma --version | head -n 1

cd /cm11
source build/envsetup.sh
lunch cm_e510-eng
if make -j"$(nproc)" recoveryimage; then
  echo "recoveryimage built within the partition size limit"
else
  echo "recoveryimage failed; measuring the ramdisk and trying trimmed variants"
  bash /scripts/analyze-ramdisk.sh
fi

IMG=out/target/product/e510/recovery.img
test -s "$IMG"
ls -l "$IMG"
test "$(stat -c %s "$IMG")" -le 5136384
