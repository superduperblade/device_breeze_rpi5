#
# LineageOS 23.2 Android TV product for Raspberry Pi 5
# Derived from Raspberry Vanilla device/brcm/rpi5/aosp_rpi5_tv.mk (Apache-2.0)
#

DEVICE_PATH := device/brcm/rpi5

# Inherit device configuration
$(call inherit-product, $(DEVICE_PATH)/device.mk)

# Inherit Android TV base first so PRODUCT_IS_ATV is set for LineageOS common config
$(call inherit-product, device/google/atv/products/atv_base.mk)

# Inherit LineageOS common TV configuration
$(call inherit-product, vendor/lineage/config/common_full_tv.mk)

PRODUCT_AAPT_PREF_CONFIG := xhdpi
PRODUCT_CHARACTERISTICS := tv

$(call enforce-product-packages-exist,com.android.ranging)

# Android TV packages
PRODUCT_PACKAGES += \
    DocumentsUI \
    LeanbackIME \
    TvProvision \
    TvSampleLeanbackLauncher \
    TvSettingsTwoPanel

# Bluetooth: Rendering, Capturing, Audio / Audio+Video / Set-top box
PRODUCT_VENDOR_PROPERTIES += \
    bluetooth.device.class_of_device=34,4,36

# Keylayout
PRODUCT_PACKAGES += \
    atv_generic_keylayout_rpi

$(call soong_config_set_bool,rpi_keylayout,use_atv_generic_keylayout_rpi,true)

# Overlays
PRODUCT_PACKAGES += \
    AndroidTvRpiOverlay \
    BluetoothRpiOverlay \
    SettingsProviderTvRpiOverlay \
    WifiRpiOverlay

# Device identifier. This must come after all inclusions.
PRODUCT_DEVICE := rpi5
PRODUCT_NAME := lineage_rpi5_tv
PRODUCT_BRAND := Raspberry
PRODUCT_MODEL := Pi 5
PRODUCT_MANUFACTURER := Raspberry
