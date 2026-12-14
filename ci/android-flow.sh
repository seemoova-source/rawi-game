#!/usr/bin/env bash
# Runs inside the reactivecircus/android-emulator-runner script step.
set -x

mkdir -p shots

echo "--- webview provider ---"
adb shell dumpsys webviewupdate | grep -E "Current WebView package" | head -2 || true

# Android 12+ shows a one-time "Viewing full screen" overlay on the first immersive
# launch; turn it off in the test device so the screenshots show the app itself.
adb shell settings put secure immersive_mode_confirmations confirmed || true

adb install -r android/out/Harb-Al-Riwayat-1.2.0-android.apk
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

# The emulator's GPU occasionally comes up with a dead color buffer and screencap
# returns a blank frame for the whole run. Wait for a real frame, restart the app
# once, and as a last resort reboot the device.
wait_screen() {
  local name="$1" tries="${2:-12}" i
  for i in $(seq 1 "$tries"); do
    shot "$name"
    if ! python3 ci/measure.py "shots/$name" 2>/dev/null | grep -q blank; then return 0; fi
    echo "frame $i blank, waiting"
    sleep 5
  done
  return 1
}

adb shell am start -n com.seemoova.rawi.valley/.MainActivity
sleep 12
if ! wait_screen android_1_shelf.png 10; then
  echo "still blank: restarting the app"
  adb shell am force-stop com.seemoova.rawi.valley || true
  sleep 3
  adb shell am start -n com.seemoova.rawi.valley/.MainActivity
  if ! wait_screen android_1_shelf.png 10; then
    echo "still blank: rebooting the emulator"
    adb reboot || true
    adb wait-for-device || true
    sleep 25
    adb shell settings put secure immersive_mode_confirmations confirmed || true
    adb shell am start -n com.seemoova.rawi.valley/.MainActivity
    wait_screen android_1_shelf.png 12 || true
  fi
fi
python3 ci/measure.py shots/android_1_shelf.png || true

# ---- "اقترح فكرة": open the form, type a real idea, send it, screenshot the result ----
XYI=$(tap_gold android_1_shelf.png idea) || true
echo "idea button at: $XYI"
if [ -n "$XYI" ]; then
  adb shell input tap $XYI
  sleep 4
  shot android_6_idea_form.png
  adb shell input text "Test%sidea%sfrom%sthe%sCI%sbuild"
  sleep 1
  adb shell input keyevent 111 || true
  sleep 1
  shot android_7_idea_typed.png
  XYS=$(tap_gold android_7_idea_typed.png send) || true
  echo "send button at: $XYS"
  [ -n "$XYS" ] && adb shell input tap $XYS
  sleep 3
  shot android_8_idea_sent.png
  sleep 6
  shot android_9_idea_after.png
  # tap the backdrop outside the panel to close it (input tap uses the rotated,
  # landscape coordinate space, so the width and height swap)
  adb shell input tap $(( BH * 7 / 8 )) $(( BW / 12 ))
  sleep 2
  shot android_9b_back_on_shelf.png
fi

# ---- offline queue: with the network off the idea must be kept and sent by itself when it returns ----
adb shell cmd connectivity airplane-mode enable || adb shell svc wifi disable || true
sleep 4
XYI2=$(tap_gold android_1_shelf.png idea) || true
echo "offline idea button at: $XYI2"
if [ -n "$XYI2" ]; then
  adb shell input tap $XYI2
  sleep 4
  adb shell input text "Offline%sidea%skept%suntil%snet"
  sleep 1
  adb shell input keyevent 111 || true
  sleep 1
  shot android_10_idea_offline_typed.png
  XYS2=$(tap_gold android_10_idea_offline_typed.png send) || true
  echo "offline send button at: $XYS2"
  [ -n "$XYS2" ] && adb shell input tap $XYS2
  sleep 3
  shot android_11_idea_offline_queued.png
  adb shell input tap $(( BH * 7 / 8 )) $(( BW / 12 ))
  sleep 2
  shot android_11b_offline_shelf_badge.png
  adb shell cmd connectivity airplane-mode disable || adb shell svc wifi enable || true
  echo "network back on, waiting for the queue to flush by itself"
  sleep 45
  shot android_12_idea_queue_flushed.png
fi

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

# ---- every novel: open its first chapter straight from the launch intent and screenshot the world ----
for nid in wadi man qalam athir mamlaka ughniya samt samtk qatil ahd noah; do
  adb shell am force-stop com.seemoova.rawi.valley || true
  sleep 1
  # the route is quoted inside the device shell so the & stays part of the extra
  adb shell "am start -n com.seemoova.rawi.valley/.MainActivity --es rawihash 'play=${nid}&1'" >/dev/null 2>&1
  wait_screen "android_world_${nid}.png" 8 || true
  sleep 2
  shot "android_world_${nid}.png"
done

echo "--- webview log ---"
adb logcat -d | grep -iE "chromium|console|Uncaught" | tail -40 || true
