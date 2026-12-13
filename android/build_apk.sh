#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$ROOT/.." && pwd)"
APP="$ROOT/app/src/main"
OUT="$ROOT/out"

: "${ANDROID_HOME:?ANDROID_HOME must be set}"
: "${KEYSTORE_PATH:?KEYSTORE_PATH must be set}"
: "${KS_PASS:?KS_PASS must be set}"
KS_ALIAS="${KS_ALIAS:-rawi}"

BT="$(ls -d "$ANDROID_HOME"/build-tools/* | grep -E '/[0-9]+(\.[0-9]+)+$' | sort -V | tail -1)"
PLATFORM_DIR="$(ls -d "$ANDROID_HOME"/platforms/android-* | grep -E '/android-[0-9]+$' | sort -V | tail -1)"
PLATFORM="$PLATFORM_DIR/android.jar"
if [ -z "$BT" ] || [ ! -f "$PLATFORM" ]; then echo 'SDK build-tools/platform not found' >&2; exit 1; fi
echo "build-tools: $BT"
echo "platform:    $PLATFORM"

rm -rf "$OUT" "$ROOT/gen" "$ROOT/classes" "$ROOT/dexout" "$ROOT/assets"
mkdir -p "$OUT" "$ROOT/gen" "$ROOT/classes" "$ROOT/dexout" "$ROOT/assets"

cp "$REPO/game/index.html" "$ROOT/assets/index.html"
echo "asset size: $(stat -c%s "$ROOT/assets/index.html") bytes"

"$BT/aapt2" compile --dir "$APP/res" -o "$OUT/res.zip"
"$BT/aapt2" link \
  -o "$OUT/base.apk" \
  -I "$PLATFORM" \
  --manifest "$APP/AndroidManifest.xml" \
  -A "$ROOT/assets" \
  --java "$ROOT/gen" \
  --min-sdk-version 24 \
  --target-sdk-version 34 \
  --version-code 5 \
  --version-name 1.1.0 \
  "$OUT/res.zip"

javac -encoding UTF-8 -source 11 -target 11 -nowarn \
  -classpath "$PLATFORM" \
  -d "$ROOT/classes" \
  $(find "$ROOT/gen" "$APP/java" -name '*.java')

"$BT/d8" --lib "$PLATFORM" --min-api 24 --output "$ROOT/dexout" \
  $(find "$ROOT/classes" -name '*.class')

(cd "$ROOT/dexout" && zip -q "$OUT/base.apk" classes.dex)

"$BT/zipalign" -f 4 "$OUT/base.apk" "$OUT/aligned.apk"
"$BT/apksigner" sign \
  --ks "$KEYSTORE_PATH" --ks-pass "pass:$KS_PASS" --ks-key-alias "$KS_ALIAS" --key-pass "pass:$KS_PASS" \
  --out "$OUT/Harb-Al-Riwayat-1.1.0-android.apk" "$OUT/aligned.apk"
"$BT/apksigner" verify --print-certs "$OUT/Harb-Al-Riwayat-1.1.0-android.apk"

"$BT/aapt2" dump badging "$OUT/Harb-Al-Riwayat-1.1.0-android.apk" | head -8
unzip -l "$OUT/Harb-Al-Riwayat-1.1.0-android.apk" | grep -E "index.html|classes.dex|AndroidManifest" || true
echo "APK bytes: $(stat -c%s "$OUT/Harb-Al-Riwayat-1.1.0-android.apk")"
