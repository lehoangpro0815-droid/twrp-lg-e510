$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base.mk)
$(call inherit-product, vendor/omni/config/common.mk)

PRODUCT_NAME := omni_e510
PRODUCT_DEVICE := e510
PRODUCT_BRAND := lge
PRODUCT_MODEL := LG-E510
PRODUCT_MANUFACTURER := LGE
PRODUCT_CHARACTERISTICS := phone

TARGET_SCREEN_HEIGHT := 480
TARGET_SCREEN_WIDTH := 320
