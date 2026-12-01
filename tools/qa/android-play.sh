#!/usr/bin/env bash
set -euo pipefail

app="$1"
apk="$2"
adb_path=$(command -v adb)
adb() { timeout --kill-after=3 25 "$adb_path" "$@"; }
install_apk() {
  local wanted="$1"
  for attempt in {1..12}; do
    if adb shell pm path android | grep -q '^package:' &&
       timeout 120 "$adb_path" install -r "$wanted" > android-install.log 2>&1; then
      cat android-install.log
      return 0
    fi
    if [[ -f android-install.log ]]; then
      cat android-install.log
      if grep -q 'INSTALL_FAILED_' android-install.log; then return 1; fi
    fi
    sleep 5
  done
  return 1
}
install_apk "$apk"
adb logcat -c
adb shell monkey -p "$app" 1 >/dev/null
# The emulator runs in landscape. Use the actual framebuffer dimensions.
sleep 18
adb exec-out screencap -p > android-title.png
read -r width height < <(python3 - <<'PY'
import struct
with open("android-title.png", "rb") as png:
    png.seek(16)
    print(*struct.unpack(">II", png.read(8)))
PY
)
tap_percent() {
  adb shell input tap "$((width * $1 / 100))" "$((height * $2 / 100))"
}
wait_for_world() {
  for attempt in {1..75}; do
    adb logcat -t 1800 -s godot:I > android-world.log
    if grep -Fq "$1" android-world.log; then return; fi
    sleep 1
  done
  adb exec-out screencap -p > android-failure.png
  echo "Timed out waiting for $1"
  return 1
}
trap 'adb logcat -t 3000 > android-start.log' EXIT
tap_percent 50 35
sleep 3

tap_percent 50 91
wait_for_world 'Kingdoms: new world saved'

adb shell input keyevent KEYCODE_HOME
sleep 3
adb shell am force-stop "$app"
if [[ -n "${3:-}" ]]; then
  install_apk "$3"
  adb shell dumpsys package "$app" > android-package.log
  grep -F 'versionName=1.0.2' android-package.log
  grep -F 'versionCode=102' android-package.log
fi
adb logcat -c

if [[ -n "${3:-}" ]]; then
  frames=$(mktemp -d)
  (
    for i in {1..36}; do
      if ! adb exec-out screencap -p > "$frames/$i.png" || [[ ! -s "$frames/$i.png" ]]; then
        rm -f "$frames/$i.png"
      fi
      sleep 0.1
    done
  ) &
  capture_pid=$!
fi
adb shell monkey -p "$app" 1 >/dev/null
sleep 12
tap_percent 50 35
wait_for_world 'Kingdoms: saved world resumed'
if [[ -n "${3:-}" ]]; then
  wait "$capture_pid"
  /usr/bin/python3 tools/qa/verify-boot-frame.py "$frames"
fi
adb shell pidof "$app"
adb logcat -t 3000 > android-start.log
if grep -E 'FATAL EXCEPTION|SCRIPT ERROR|Parse Error|Failed to load script' android-start.log; then exit 1; fi
