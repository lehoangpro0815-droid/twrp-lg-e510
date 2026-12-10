TARGET_ARCH := arm
TARGET_ARCH_VARIANT := armv6-vfp
TARGET_CPU_ABI := armeabi
TARGET_CPU_ABI2 := armeabi-v6l
# bionic needs a CPU variant; "arm11" selects libc/arch-arm/arm11 (ARM1136,
# ARMv6) instead of the ARMv7-tuned "generic" fallback, whose Thumb code does
# not assemble for ARMv6. Copied from device/qcom/msm7x27/BoardConfigCommon.mk.
TARGET_CPU_VARIANT := arm11
ARCH_ARM_HAVE_TLS_REGISTER := true
TARGET_ARCH_LOWMEM := true
TARGET_BOARD_PLATFORM := msm7x27
TARGET_BOOTLOADER_BOARD_NAME := e510
TARGET_OTA_ASSERT_DEVICE := univa,e510
RECOVERY_VARIANT := twrp

# Build the 2.6.35 kernel from source instead of using the 3.3 MiB prebuilt
# zImage: a gzip kernel plus the TWRP ramdisk does not fit in the 5 MiB
# recovery partition, but the same kernel built with LZMA (CONFIG_KERNEL_LZMA,
# about 1 MiB smaller than gzip) does. The workflow also enables
# CONFIG_RD_LZMA so the ramdisk can be LZMA compressed. XZ is deliberately
# avoided: the XZ build bootlooped on this device.
TARGET_KERNEL_SOURCE := kernel/lge/msm7x27
TARGET_KERNEL_CONFIG := cyanogenmod_e510_defconfig
BOARD_KERNEL_CMDLINE := mem=471M console=ttyMSM2,115200n8 androidboot.hardware=e510
BOARD_KERNEL_BASE := 0x12800000
BOARD_KERNEL_PAGESIZE := 2048

BOARD_BOOTIMAGE_PARTITION_SIZE := 0x00440000
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 0x00500000
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 0x0e600000
BOARD_USERDATAIMAGE_PARTITION_SIZE := 0x09f80000
BOARD_FLASH_BLOCK_SIZE := 131072

BOARD_HAS_NO_SELECT_BUTTON := true
TARGET_RECOVERY_FSTAB := device/lge/e510/recovery.fstab
TARGET_RECOVERY_PIXEL_FORMAT := RGB_565
# Same as device/qcom/msm7x27: the old Adreno/ICS blobs and this 2.6.35 kernel
# are happier without PIE.
TARGET_DISABLE_ARM_PIE := true
TARGET_RECOVERY_LCD_BACKLIGHT_PATH := /sys/class/leds/lcd-backlight/brightness
DEVICE_RESOLUTION := 320x480

TW_BRIGHTNESS_PATH := /sys/class/leds/lcd-backlight/brightness
TW_MAX_BRIGHTNESS := 255
TW_NO_SCREEN_BLANK := true
TW_NO_REBOOT_BOOTLOADER := true

# Recovery partition is only 5 MiB (0x00500000) and the kernel alone takes
# ~3.1 MiB, so keep the ramdisk as small as possible (TWRP 2.8.1 flags).
TW_EXCLUDE_SUPERSU := true
TW_EXCLUDE_ENCRYPTED_BACKUPS := true
TW_EXCLUDE_MTP := true
TW_NO_EXFAT := true
TW_NO_EXFAT_FUSE := true
# Strip target binaries, otherwise the unstripped recovery binary alone does
# not fit in the ramdisk.
TARGET_STRIP_MODULE := true
