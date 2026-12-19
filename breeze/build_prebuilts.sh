#!/bin/bash
# Builds Breeze Launcher with Gradle and stages its APK as a prebuilt for Soong.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AOSP_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
# Link release keys (kept outside git) into the source tree when present.
KEYS_SRC="${BREEZE_KEYS_DIR:-/mnt/aosp/breeze-keys}"
if [ -f "$KEYS_SRC/releasekey.x509.pem" ] && [ -d "$AOSP_ROOT/device/brcm/rpi5" ]; then
  ln -sfn "$KEYS_SRC" "$AOSP_ROOT/breeze-keys"
  mkdir -p "$AOSP_ROOT/vendor/lineage-priv"
  ln -sfn "$KEYS_SRC" "$AOSP_ROOT/vendor/lineage-priv/keys"
fi
# SetupWraith is replaced by Breeze's launcher setup wizard; drop its inert Lineage ATV overlays.
ATV_MK="$AOSP_ROOT/device/lineage/atv/lineage_atv.mk"
if [ -f "$ATV_MK" ] && grep -q "LineageGoogleSetupWraithOverlay" "$ATV_MK"; then
  sed -i '/^# GMS RROs$/,+3c\# GMS RROs: SetupWraith removed by Breeze OS (SetupWraithPrebuilt not shipped)' "$ATV_MK"
fi
if [ -n "${BREEZE_LAUNCHER_DIR:-}" ]; then
  LAUNCHER_DIR="$BREEZE_LAUNCHER_DIR"
elif [ -d "$SCRIPT_DIR/../../../../packages/apps/BreezeLauncher/app" ]; then
  LAUNCHER_DIR="$(cd "$SCRIPT_DIR/../../../../packages/apps/BreezeLauncher" && pwd)"
else
  LAUNCHER_DIR="/mnt/aosp/breeze/breeze-launcher"
fi
# Make sure third-party prebuilts (Wholphin, Jellyfin, MindTheGapps minimal) are staged.
if [ ! -f "$SCRIPT_DIR/prebuilt/Wholphin.apk" ] || [ ! -f "$SCRIPT_DIR/prebuilt/Jellyfin.apk" ] || [ ! -d "$SCRIPT_DIR/gapps-prebuilt/product" ]; then
  "$SCRIPT_DIR/fetch_prebuilts.sh"
fi

export ANDROID_HOME="${ANDROID_HOME:-/mnt/aosp/android-sdk}"
export JAVA_HOME="${JAVA_HOME:-/usr/lib/jvm/java-21-openjdk-amd64}"
cd "$LAUNCHER_DIR"
./gradlew "${BREEZE_LAUNCHER_GRADLE_TASK:-assembleDebug}" --no-daemon
APK_SRC="${BREEZE_LAUNCHER_APK:-$LAUNCHER_DIR/app/build/outputs/apk/debug/app-debug.apk}"
cp "$APK_SRC" "$SCRIPT_DIR/BreezeLauncher.apk"
ls -lh "$SCRIPT_DIR/BreezeLauncher.apk"

# Generate the Breeze boot animation when the bootanimation repo is present.
BOOTANIM_DIR="$SCRIPT_DIR/../../../breeze/bootanimation"
if [ -f "$BOOTANIM_DIR/generate_bootanimation.py" ] && [ ! -f "$BOOTANIM_DIR/bootanimation.zip" ]; then
  echo "Generating Breeze boot animation in $BOOTANIM_DIR"
  (cd "$BOOTANIM_DIR" && python3 generate_bootanimation.py)
fi
