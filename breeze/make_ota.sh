#!/bin/bash
# Build a signed Breeze OS update bundle from built target images.
# Output: ${BREEZE_RELEASE_DIR:-/mnt/aosp/releases}/breeze-ota-<fingerprint>.zip
set -euo pipefail
ANDROID_BUILD_TOP="${ANDROID_BUILD_TOP:-/mnt/aosp/lineage}"
PRODUCT_OUT="${ANDROID_PRODUCT_OUT:-$ANDROID_BUILD_TOP/out/target/product/rpi5}"
KEYS_DIR="${BREEZE_KEYS_DIR:-$ANDROID_BUILD_TOP/breeze-keys}"
RELEASE_DIR="${BREEZE_RELEASE_DIR:-/mnt/aosp/releases}"
VARIANT="${BREEZE_BUILD_VARIANT:-user}"
for img in boot.img system.img vendor.img; do
  if [ ! -f "$PRODUCT_OUT/$img" ]; then
    echo "Missing $PRODUCT_OUT/$img - build bootimage systemimage vendorimage first." >&2
    exit 1
  fi
done
for key in releasekey.pk8 releasekey.x509.pem; do
  if [ ! -f "$KEYS_DIR/$key" ]; then
    echo "Missing signing key $KEYS_DIR/$key (see breeze-manifest/RELEASING.md)." >&2
    exit 1
  fi
done
mkdir -p "$RELEASE_DIR"
FINGERPRINT=$(cat "$PRODUCT_OUT/build_fingerprint-lineage_rpi5_tv.txt" 2>/dev/null || date -u +%Y%m%dT%H%M%SZ)
SAFE_NAME=$(echo "$FINGERPRINT" | tr -c 'A-Za-z0-9._-' '_')
STAGE=$(mktemp -d /tmp/breeze-ota.XXXXXX)
trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$STAGE/META-INF/com/android"
cp "$PRODUCT_OUT/boot.img" "$PRODUCT_OUT/system.img" "$PRODUCT_OUT/vendor.img" "$STAGE/"
cp "$ANDROID_BUILD_TOP/device/brcm/rpi5/mkimg.sh" "$STAGE/rpi5-mkimg.sh" 2>/dev/null || true
cat > "$STAGE/ota-info.txt" <<INFO
breeze_ota_format=1
product=lineage_rpi5_tv
device=rpi5
variant=$VARIANT
fingerprint=$FINGERPRINT
built_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)
images=boot.img,system.img,vendor.img
apply=hint: verify SHA256SUMS/signature then flash images with rpi5-mkimg.sh or dd boot->p1/system->p5/vendor->p6
INFO
(cd "$STAGE" && sha256sum boot.img system.img vendor.img ota-info.txt > SHA256SUMS)
openssl dgst -sha256 -sign "$KEYS_DIR/releasekey.pk8" -out "$STAGE/SHA256SUMS.sig" "$STAGE/SHA256SUMS"
cp "$KEYS_DIR/releasekey.x509.pem" "$STAGE/releasekey.x509.pem"
UNSIGNED="$STAGE/unsigned.zip"
(cd "$STAGE" && zip -q -r -0 "$UNSIGNED" boot.img system.img vendor.img ota-info.txt SHA256SUMS SHA256SUMS.sig releasekey.x509.pem rpi5-mkimg.sh 2>/dev/null || zip -q -r -0 "$UNSIGNED" boot.img system.img vendor.img ota-info.txt SHA256SUMS SHA256SUMS.sig releasekey.x509.pem)
SIGNAPK="$ANDROID_BUILD_TOP/out/host/linux-x86/framework/signapk.jar"
LIBCONSCRYPT="$ANDROID_BUILD_TOP/out/host/linux-x86/lib64"
OUT_ZIP="$RELEASE_DIR/breeze-ota-$SAFE_NAME.zip"
if [ -f "$SIGNAPK" ]; then
  LD_LIBRARY_PATH="$LIBCONSCRYPT" java -jar "$SIGNAPK" -w \
    "$KEYS_DIR/releasekey.x509.pem" "$KEYS_DIR/releasekey.pk8" "$UNSIGNED" "$OUT_ZIP"
else
  echo "signapk.jar not found; keeping unsigned zip (run make signapk first)." >&2
  cp "$UNSIGNED" "$OUT_ZIP"
fi
(cd "$RELEASE_DIR" && sha256sum "$(basename "$OUT_ZIP")" > "$(basename "$OUT_ZIP").sha256")
echo "$OUT_ZIP"
