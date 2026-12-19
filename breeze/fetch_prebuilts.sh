#!/bin/bash
# Fetch/stage the preinstalled third-party APKs and Google Play (MindTheGapps minimal)
# into gitignored directories under device/brcm/rpi5/breeze. Run before lunch/make.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CACHE_DIR="${BREEZE_PREBUILT_CACHE:-/mnt/aosp/tmp}"
mkdir -p "$SCRIPT_DIR/prebuilt" "$CACHE_DIR/wholphin" "$CACHE_DIR/jellyfin-tv" "$CACHE_DIR/mindthegapps"

fetch_verified() {
  local url="$1" sha="$2" dest="$3"
  if [ ! -f "$dest" ] || ! echo "$sha  $dest" | sha256sum -c --status; then
    echo "Downloading $url"
    curl -fL --retry 3 --connect-timeout 20 -o "$dest.part" "$url"
    if ! echo "$sha  $dest.part" | sha256sum -c --status; then
      echo "sha256 verification failed for $url" >&2
      rm -f "$dest.part"
      exit 1
    fi
    mv "$dest.part" "$dest"
  fi
}

# Wholphin v1.1.2 (GPL-2.0, damontecres/Wholphin), arm64-v8a APK
WHOLPHIN_APK="$CACHE_DIR/wholphin/Wholphin-arm64-v8a.apk"
fetch_verified \
  "https://github.com/damontecres/Wholphin/releases/download/v1.1.2/Wholphin-arm64-v8a.apk" \
  "5c1cec6cae94614fb7e561017bfb73adc8c621390ea31492893bb6307cff7144" \
  "$WHOLPHIN_APK"
cp -f "$WHOLPHIN_APK" "$SCRIPT_DIR/prebuilt/Wholphin.apk"

# Official Jellyfin Android TV app v0.20.2 (GPL-2.0, jellyfin/jellyfin-androidtv)
JELLYFIN_APK="$CACHE_DIR/jellyfin-tv/jellyfin-androidtv-v0.20.2-release.apk"
fetch_verified \
  "https://github.com/jellyfin/jellyfin-androidtv/releases/download/v0.20.2/jellyfin-androidtv-v0.20.2-release.apk" \
  "c7e2c84f916a43d8403b117d64cfd289d0fac16fa86233e9aa06acdf90ac9701" \
  "$JELLYFIN_APK"
cp -f "$JELLYFIN_APK" "$SCRIPT_DIR/prebuilt/Jellyfin.apk"

# Google Play (MindTheGapps 16.0.0 arm64 ATV minimal) - SetupWraith removed during staging
MTG_ZIP="$CACHE_DIR/mindthegapps/mtg.zip"
fetch_verified \
  "https://github.com/MindTheGapps/16.0.0-arm64-ATV/releases/download/MindTheGapps-16.0.0-arm64-ATV-20261128_211955/MindTheGapps-16.0.0-arm64-ATV-minimal-20261128_212128.zip" \
  "fb5f1420127f7bfa21db6840414c24d93b9f52a97a2893cbe23a7fe9ea8e5ec1" \
  "$MTG_ZIP"
python3 "$SCRIPT_DIR/stage_gapps.py" "$MTG_ZIP" "$SCRIPT_DIR/gapps-prebuilt"
ls -lh "$SCRIPT_DIR/prebuilt/Wholphin.apk" "$SCRIPT_DIR/prebuilt/Jellyfin.apk"
du -sh "$SCRIPT_DIR/gapps-prebuilt"
