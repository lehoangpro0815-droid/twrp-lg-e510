#!/bin/bash
set -euxo pipefail

export DEBIAN_FRONTEND=noninteractive
export LC_ALL=C

cat > /etc/apt/sources.list <<'SOURCES'
deb [trusted=yes] http://old-releases.ubuntu.com/ubuntu trusty main universe restricted multiverse
deb [trusted=yes] http://old-releases.ubuntu.com/ubuntu trusty-updates main universe restricted multiverse
deb [trusted=yes] http://old-releases.ubuntu.com/ubuntu trusty-security main universe restricted multiverse
SOURCES

apt-get update
apt-get install -y --no-install-recommends \
  bison build-essential curl flex g++-4.8 g++-4.8-multilib g++-multilib \
  gcc-4.8 gcc-4.8-multilib gcc-multilib git-core gnupg gperf \
  lib32ncurses5-dev lib32readline-gplv2-dev lib32z1-dev libc6-dev-i386 \
  libesd0-dev libncurses5-dev libsdl1.2-dev libssl-dev libwxgtk2.8-dev \
  libxml2-utils lzop openjdk-7-jdk pngcrush schedtool squashfs-tools \
  xsltproc zip zlib1g-dev

export JAVA_HOME=/usr/lib/jvm/java-7-openjdk-amd64
export PATH="$JAVA_HOME/bin:$PATH"

java -version
gcc --version | head -n 1

cd /omni
source build/envsetup.sh
lunch omni_e510-eng
make -j4 recoveryimage

test -s out/target/product/e510/recovery.img
ls -lh out/target/product/e510/recovery.img
