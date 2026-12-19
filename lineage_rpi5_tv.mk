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

# Preinstalled media apps (official GitHub Releases APKs; staged by breeze/fetch_prebuilts.sh)
PRODUCT_PACKAGES += \
    Wholphin \
    Jellyfin

# Google Play (MindTheGapps 16.0.0 arm64 ATV minimal; SetupWraithPrebuilt stripped so the
# Breeze launcher/setup wizard owns first boot). Staged by breeze/fetch_prebuilts.sh.
PRODUCT_COPY_FILES += \
    $(call find-copy-subdir-files,*,device/brcm/rpi5/breeze/gapps-prebuilt,system)

# Breeze OS launcher (privileged prebuilt) + first-boot setup wizard.
# The Breeze launcher owns HOME and sets the provisioning bits on setup finish/skip;
# upstream TvProvision and the sample leanback launcher are not shipped.
PRODUCT_PACKAGES += \
    BreezeLauncher \
    breeze_privapp_permissions \
    breeze_default_permissions

# Android TV packages
PRODUCT_PACKAGES += \
    DocumentsUI \
    LeanbackIME \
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
    BreezeSystemUiOverlay \
    BreezeTvSettingsOverlay \
    AndroidTvRpiOverlay \
    BluetoothRpiOverlay \
    SettingsProviderTvRpiOverlay \
    WifiRpiOverlay


# Phase 7: HDMI-CEC / refresh-rate (24p film cadence where supported) / fast-boot defaults
PRODUCT_PROPERTY_OVERRIDES += \
    ro.setupwizard.mode=DISABLED \
    ro.surface_flinger.enable_frame_rate_override=true \
    ro.surface_flinger.use_content_detection_for_refresh_rate=true \
    ro.surface_flinger.refresh_rate_switching=true \
    pm.dexopt.first-boot=verify

# Device identifier. This must come after all inclusions.
PRODUCT_DEVICE := rpi5
PRODUCT_NAME := lineage_rpi5_tv
PRODUCT_BRAND := Raspberry
PRODUCT_MODEL := Pi 5
PRODUCT_MANUFACTURER := Raspberry
