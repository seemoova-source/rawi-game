#!/usr/bin/env bash
# Runs inside the reactivecircus/android-emulator-runner script step.
set -x

mkdir -p shots

adb install -r android/out/Rawi-Valley-1.0.0-android.apk
adb logcat -c || true

for M in 0 1 2 3 4; do
  adb shell am force-stop com.seemoova.rawi.valley
  adb shell am start -n com.seemoova.rawi.valley/.MainActivity --ei mode "$M"
  sleep 20
  adb exec-out screencap -p > "shots/android_mode_${M}.png"
  python3 ci/measure.py "shots/android_mode_${M}.png" || true
done

echo "--- webview log ---"
adb logcat -d -s RAWIWEB:V | grep -E "mode|view size|probe" | tail -40 || true
