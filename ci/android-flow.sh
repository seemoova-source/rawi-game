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

adb shell am start -n com.seemoova.rawi.valley/.MainActivity
sleep 35
adb exec-out screencap -p > shots/android_1_shelf.png
python3 ci/measure.py shots/android_1_shelf.png || true

XY=$(python3 ci/find_gold.py shots/android_1_shelf.png open)
echo "open button at: $XY"
adb shell input tap $XY
sleep 5
adb exec-out screencap -p > shots/android_2_chapters.png
python3 ci/measure.py shots/android_2_chapters.png || true

XY2=$(python3 ci/find_gold.py shots/android_2_chapters.png badge)
echo "start badge at: $XY2"
adb shell input tap $XY2
sleep 6
adb exec-out screencap -p > shots/android_3_stage.png
python3 ci/measure.py shots/android_3_stage.png || true

WM=$(adb shell wm size | tr -d '\r' | awk -F': ' '{print $2}')
BW=${WM%x*}; BH=${WM#*x}
DENS=$(adb shell wm density | tr -d '\r' | grep -oE '[0-9]+' | head -1)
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
adb exec-out screencap -p > shots/android_4_fight.png

# keyboard attack + skill
adb shell input keyevent 62
sleep 1
adb shell input keyevent 33
sleep 3
adb exec-out screencap -p > shots/android_5_fight_later.png
python3 ci/measure.py shots/android_5_fight_later.png || true

# ---- second world: the leftmost card on the shelf is «مملكة ما وراء الزمن» ----
adb shell am force-stop com.seemoova.rawi.valley || true
sleep 2
adb shell am start -n com.seemoova.rawi.valley/.MainActivity
sleep 14
adb exec-out screencap -p > shots/android_6_shelf_again.png
XY3=$(python3 ci/find_gold.py shots/android_6_shelf_again.png open-left)
echo "leftmost open button at: $XY3"
adb shell input tap $XY3
sleep 5
adb exec-out screencap -p > shots/android_7_newworld_chapters.png
python3 ci/measure.py shots/android_7_newworld_chapters.png || true
XY4=$(python3 ci/find_gold.py shots/android_7_newworld_chapters.png badge)
echo "start badge at: $XY4"
adb shell input tap $XY4
sleep 7
adb exec-out screencap -p > shots/android_8_newworld_stage.png
python3 ci/measure.py shots/android_8_newworld_stage.png || true

echo "--- webview log ---"
adb logcat -d -s RAWIWEB:V | grep -E "view size|probe|console" | tail -20 || true
echo "--- resumed activity ---"
adb shell dumpsys activity activities | grep -i "mResumedActivity" | head -3 || true
