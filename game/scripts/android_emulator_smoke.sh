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
  adb logcat -b all -d > game/build/android-emulator-logcat.txt || true
  echo "::error::Android emulator did not finish booting within 120 seconds."
  exit 1
fi

adb shell getprop ro.build.version.release > game/build/android-emulator-version.txt
adb shell getprop ro.product.cpu.abi >> game/build/android-emulator-version.txt
adb logcat -c
sha256sum game/build/LuoCraftGame-emulator.apk > game/build/android-emulator-apk.sha256
adb install -r game/build/LuoCraftGame-emulator.apk
adb shell monkey -p com.luoscreations.luocraftgame 1
# Android 15 displays its immersive-mode confirmation on first launch.
# The emulator is 1920x1080; tap the dialog's Got it button, not its body.
sleep 3
adb shell input tap 1460 500
sleep 3
adb shell input tap 1460 500
sleep 10

launched=0
for attempt in $(seq 1 45); do
  if adb shell pidof com.luoscreations.luocraftgame >/dev/null 2>&1; then
    launched=1
    break
  fi
  sleep 1
done

# Wait for the game scene to finish constructing; a live Android process alone is not readiness.
ready=0
for attempt in $(seq 1 60); do
  if adb logcat -d | grep -Fq "AETHERWILD_GAMEPLAY_READY"; then
    ready=1
    break
  fi
  sleep 1
done
if [ "$ready" -ne 1 ]; then
  adb logcat -b all -v threadtime -d > game/build/android-emulator-logcat.txt
  echo "::error::Aetherwild did not report gameplay readiness within 60 seconds."
  exit 1
fi

sleep 3
adb logcat -b all -v threadtime -d > game/build/android-emulator-logcat.txt
adb shell dumpsys package com.luoscreations.luocraftgame > game/build/android-package-dump.txt || true
adb shell dumpsys activity activities > game/build/android-activities.txt || true
adb shell screencap -p /sdcard/luo-craft-emulator.png
adb pull /sdcard/luo-craft-emulator.png game/build/android-emulator-screenshot.png

if [ "$launched" -ne 1 ]; then
  grep -Ei -C 8 "Godot|AndroidRuntime|FATAL|Exception|error|failed|libgodot|dlopen|OpenGL|Vulkan" game/build/android-emulator-logcat.txt || cat game/build/android-emulator-logcat.txt
  echo "::error::Luo Craft process did not stay alive after launch."
  exit 1
fi

if grep -E "Godot.*(Can.t run project|ERROR|Error:)|GodotFragment.*(Engine initialization failed|Unable to setup the Godot engine)|FATAL EXCEPTION.*com\\.luoscreations\\.luocraftgame|com\\.luoscreations\\.luocraftgame.*(SIGSEGV|Fatal signal)" game/build/android-emulator-logcat.txt; then
  grep -Ei -C 12 "Godot|AndroidRuntime|FATAL|Exception|error|failed|libgodot|dlopen|OpenGL|Vulkan" game/build/android-emulator-logcat.txt || true
  echo "::error::Android logcat contains a fatal startup error."
  exit 1
fi

grep -E "mResumedActivity|topResumedActivity" game/build/android-activities.txt
grep -Fq "SCREEN_ORIENTATION_LANDSCAPE" game/build/android-activities.txt || { echo "::error::Android activity did not request landscape orientation."; exit 1; }
test -s game/build/android-emulator-screenshot.png || { echo "::error::Android emulator screenshot was not captured."; exit 1; }
grep -F "AETHERWILD_GAMEPLAY_READY renderer=mobile driver=vulkan" game/build/android-emulator-logcat.txt || { echo "::error::Android did not use the expected Mobile/Vulkan renderer."; exit 1; }
if grep -E "Fragment shader active uniforms exceed GL_MAX_FRAGMENT_UNIFORM_VECTORS|SceneShaderGLES3: Program linking failed|CanvasShaderGLES3: Program linking failed|SkyShaderGLES3: Program linking failed" game/build/android-emulator-logcat.txt; then
  echo "::error::Android GLES shader compilation failed; the gameplay frame cannot be trusted."
  exit 1
fi
python3 game/scripts/verify_screenshot.py game/build/android-emulator-screenshot.png
if adb shell uiautomator dump /sdcard/window.xml >/dev/null 2>&1; then
  adb pull /sdcard/window.xml game/build/android-window.xml >/dev/null 2>&1 || true
  if grep -Eiq "Viewing full screen|Got it" game/build/android-window.xml; then
    echo "::error::Android immersive-mode prompt was not dismissed; screenshot is not gameplay."
    exit 1
  fi
fi
echo "Android emulator landscape launch and gameplay screenshot checks passed."
