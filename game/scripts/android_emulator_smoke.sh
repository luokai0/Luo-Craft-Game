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

launched=0
for attempt in $(seq 1 45); do
  if adb shell pidof com.luoscreations.luocraftgame >/dev/null 2>&1; then
    launched=1
    break
  fi
  sleep 1
done
if [ "$launched" -ne 1 ]; then
  adb logcat -b all -v threadtime -d > game/build/android-emulator-logcat.txt
  echo "::error::Luo Craft process did not stay alive after launch."
  exit 1
fi

# Wait for the actual game scene before asking Android UIAutomator for the window tree.
# On a cold Android 15 boot, uiautomator can return success before its XML file exists.
ready=0
for attempt in $(seq 1 90); do
  if adb logcat -d | grep -F "AETHERWILD_GAMEPLAY_READY" >/dev/null; then
    ready=1
    break
  fi
  sleep 1
done
if [ "$ready" -ne 1 ]; then
  adb logcat -b all -v threadtime -d > game/build/android-emulator-logcat.txt
  adb shell dumpsys activity activities > game/build/android-activities.txt || true
  echo "::error::Aetherwild did not report gameplay readiness within 90 seconds."
  exit 1
fi

# Android 15's immersive-mode confirmation moves with emulator density/resolution.
# Read the real accessibility bounds; never assume a dump succeeded unless its file exists.
window_dumped=0
for attempt in $(seq 1 8); do
  adb shell rm -f /sdcard/window.xml >/dev/null 2>&1 || true
  if timeout 10s adb shell uiautomator dump /sdcard/window.xml >/dev/null 2>&1 \
      && adb shell test -s /sdcard/window.xml >/dev/null 2>&1; then
    adb shell cat /sdcard/window.xml > game/build/android-window-before.xml
    window_dumped=1
    if grep -Eiq "Viewing full screen|Got it" game/build/android-window-before.xml; then
      if tap_coordinates="$(python3 - game/build/android-window-before.xml <<'PY'
import re
import sys
import xml.etree.ElementTree as ET

root = ET.parse(sys.argv[1]).getroot()
for node in root.iter():
    text = node.attrib.get("text", "").strip().lower()
    description = node.attrib.get("content-desc", "").strip().lower()
    if text == "got it" or description == "got it":
        match = re.fullmatch(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", node.attrib.get("bounds", ""))
        if match:
            x1, y1, x2, y2 = map(int, match.groups())
            print((x1 + x2) // 2, (y1 + y2) // 2)
            raise SystemExit(0)
raise SystemExit(1)
PY
)"; then
        read -r tap_x tap_y <<< "$tap_coordinates"
        echo "Dismissing Android immersive prompt at $tap_x,$tap_y"
        adb shell input tap "$tap_x" "$tap_y"
        sleep 2
        window_dumped=0
        continue
      fi
      echo "::error::Immersive prompt found, but its Got it button bounds could not be resolved."
      break
    fi
    break
  fi
  sleep 1
done

# Capture diagnostics before any UI or screenshot assertion can fail.
sleep 3
adb logcat -b all -v threadtime -d > game/build/android-emulator-logcat.txt
adb shell dumpsys package com.luoscreations.luocraftgame > game/build/android-package-dump.txt || true
adb shell dumpsys activity activities > game/build/android-activities.txt || true
adb shell screencap -p /sdcard/luo-craft-emulator.png
adb pull /sdcard/luo-craft-emulator.png game/build/android-emulator-screenshot.png

if [ "$window_dumped" -ne 1 ]; then
  echo "::error::Android UIAutomator could not produce a readable window hierarchy after gameplay startup."
  exit 1
fi
if grep -Eiq "Viewing full screen|Got it" game/build/android-window-before.xml; then
  echo "::error::Android immersive-mode prompt remains visible after accessibility-based dismissal."
  exit 1
fi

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
grep -F "AETHERWILD_RENDER_PROBE" game/build/android-emulator-logcat.txt || { echo "::error::The game did not produce a render-health probe."; exit 1; }
grep -E "AETHERWILD_RENDER_PROBE .*camera=true player=true hud=true world_children=[1-9][0-9]* .*camera_distance=([3-9]|[1-9][0-9]+)\.[0-9]+" game/build/android-emulator-logcat.txt || { echo "::error::Third-person camera remained too close to its pivot; gameplay framing is invalid."; exit 1; }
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
