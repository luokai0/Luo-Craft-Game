#!/usr/bin/env bash
set -euo pipefail

mkdir -p game/build
adb devices -l
adb wait-for-device

booted=0
for attempt in $(seq 1 60); do
  if [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; then
    booted=1
    break
  fi
  sleep 2
done
if [ "$booted" -ne 1 ]; then
  adb logcat -d > game/build/android-emulator-logcat.txt || true
  echo "::error::Android emulator did not finish booting within 120 seconds."
  exit 1
fi

adb logcat -c
adb install -r game/build/LuoCraftGame.apk
adb shell monkey -p com.luoscreations.luocraftgame 1

launched=0
for attempt in $(seq 1 45); do
  if adb shell pidof com.luoscreations.luocraftgame >/dev/null 2>&1; then
    launched=1
    break
  fi
  sleep 1
done

sleep 5
adb logcat -d > game/build/android-emulator-logcat.txt
if [ "$launched" -ne 1 ]; then
  cat game/build/android-emulator-logcat.txt
  echo "::error::Luo Craft process did not stay alive after launch."
  exit 1
fi

if grep -E "FATAL EXCEPTION|Unable to setup the Godot engine|SCRIPT ERROR|SIGSEGV" game/build/android-emulator-logcat.txt; then
  echo "::error::Android logcat contains a fatal startup error."
  exit 1
fi

adb shell dumpsys activity activities | grep -E "mResumedActivity|topResumedActivity"
echo "Android emulator launch smoke test passed."
