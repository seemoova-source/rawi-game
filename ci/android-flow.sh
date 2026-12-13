#!/usr/bin/env bash
# Runs inside the reactivecircus/android-emulator-runner script step.
set -x

mkdir -p shots

echo "--- webview provider ---"
adb shell dumpsys webviewupdate | grep -E "Current WebView package" | head -2 || true

# Android 12+ shows a one-time "Viewing full screen" overlay on the first immersive
# launch; turn it off in the test device so the screenshots show the app itself.
adb shell settings put secure immersive_mode_confirmations confirmed || true

adb install -r android/out/Harb-Al-Riwayat-1.1.0-android.apk
adb logcat -c || true

shot() { adb exec-out screencap -p > "shots/$1"; }

# tap_gold <png> <mode>: retakes the screenshot until the gold target is found (the
# shelf needs a few seconds to decode the inlined images), then prints "x y".
tap_gold() {
  local png="$1" mode="$2" i xy
  for i in 1 2 3 4 5; do
    xy=$(python3 ci/find_gold.py "shots/$png" "$mode" 2>/dev/null) || xy=""
    if [ -n "$xy" ]; then echo "$xy"; return 0; fi
    sleep 6
    shot "$png"
  done
  return 1
}

WM=$(adb shell wm size | tr -d '\r' | awk -F': ' '{print $2}')
BW=${WM%x*}; BH=${WM#*x}
DENS=$(adb shell wm density | tr -d '\r' | grep -oE '[0-9]+' | head -1)

adb shell am start -n com.seemoova.rawi.valley/.MainActivity
sleep 30
shot android_1_shelf.png
python3 ci/measure.py shots/android_1_shelf.png || true

XY=$(tap_gold android_1_shelf.png open-left) || true
echo "open button at: $XY"
[ -n "$XY" ] && adb shell input tap $XY
sleep 5
shot android_2_chapters.png
python3 ci/measure.py shots/android_2_chapters.png || true

XY2=$(tap_gold android_2_chapters.png badge) || true
echo "start badge at: $XY2"
[ -n "$XY2" ] && adb shell input tap $XY2
sleep 6
shot android_3_stage.png
python3 ci/measure.py shots/android_3_stage.png || true

# the rest of the shelf: its nav buttons page it, so every novel is on record
for i in 1 2; do adb shell input tap 142 145; sleep 2; done
shot android_1b_shelf_scrolled.png
for i in 1 2; do adb shell input tap 142 145; sleep 2; done
shot android_1c_shelf_end.png
for i in 1 2 3 4; do adb shell input tap 55 145; sleep 1; done
sleep 2

SP=$(( 88 * DENS / 160 ))
BY=$(( BH * 897 / 1000 ))
echo "screen ${BW}x${BH} density $DENS spacing $SP button row y $BY"

# the three HUD buttons: ضربة / مهارة / استدعاء
adb shell input tap $((BW / 2 - SP)) $BY
sleep 1
adb shell input tap $((BW / 2)) $BY
sleep 1
adb shell input tap $((BW / 2 + SP)) $BY
sleep 2
shot android_4_fight.png

# keyboard attack + skill
adb shell input keyevent 62
sleep 1
adb shell input keyevent 33
sleep 3
shot android_5_fight_later.png
python3 ci/measure.py shots/android_5_fight_later.png || true

echo "--- webview log ---"
adb logcat -d | grep -iE "chromium|console|Uncaught" | tail -40 || true
