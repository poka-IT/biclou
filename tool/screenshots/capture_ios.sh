#!/bin/sh
# App Store screenshots, from the repository root:
#
#   tool/screenshots/capture_ios.sh [simulator name]   (default: iPhone 18 Pro)
#
# Runs integration_test/screenshots_test.dart (fictional data, real map
# tiles) on an iOS simulator, its status bar set to 08:41, full battery
# and Wi-Fi, like tool/screenshots/capture.sh does on Android. The app
# prints `BICLOU-SHOT <name>` when a screen is ready and this script
# captures the simulator screen. The notification shade captures
# (`BICLOU-SHADE`) are Android only.
#
# Raw captures land in build/screenshots/ios/; tool/screenshots/frame.py
# then makes the captioned store images. keys.json at the root gives the
# CARTO tiles, as for `flutter run`.
set -eu

cd "$(dirname "$0")/../.."
NAME=${1:-iPhone 18 Pro}
OUT=build/screenshots/ios
UDID=$(xcrun simctl list devices available | grep -m 1 "    $NAME (" | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
[ -n "$UDID" ] || { echo "no simulator named $NAME" >&2; exit 1; }

xcrun simctl boot "$UDID" 2> /dev/null || true
xcrun simctl bootstatus "$UDID" -b > /dev/null
xcrun simctl status_bar "$UDID" override --time 08:41 --dataNetwork wifi \
  --wifiMode active --wifiBars 3 --cellularMode notSupported \
  --batteryState charged --batteryLevel 100

mkdir -p "$OUT"
rm -f "$OUT"/*.png

# `flutter drive` does not relay the app's output on iOS: the markers are
# read from the simulator's unified log, through a FIFO so that both
# readers can be killed at the end.
FIFO=$(mktemp -u)
mkfifo "$FIFO"
xcrun simctl spawn "$UDID" log stream --level debug --style compact \
  --predicate 'eventMessage CONTAINS "BICLOU-"' > "$FIFO" &
LOG=$!

watch_markers() {
  while IFS= read -r line; do
    case $line in
      *BICLOU-SHOT\ *)
        name=${line##*BICLOU-SHOT }
        xcrun simctl io "$UDID" screenshot "$OUT/$name.png" > /dev/null 2>&1
        echo "capture: $name"
        ;;
      *BICLOU-MISSING* | *BICLOU-ALERT* | *BICLOU-CLOCK*) echo "$line" ;;
    esac
  done
}
watch_markers < "$FIFO" &
WATCH=$!

finish() {
  kill $LOG $WATCH 2> /dev/null || true
  rm -f "$FIFO"
  xcrun simctl status_bar "$UDID" clear
}
trap finish EXIT

KEYS=
[ -f keys.json ] && KEYS=--dart-define-from-file=keys.json
${FLUTTER:-fvm flutter} drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/screenshots_test.dart \
  --keep-app-running \
  -d "$UDID" $KEYS
sleep 2

for name in carte carte-clair station itineraire liberer trajet fin-trajet ami; do
  [ -f "$OUT/$name.png" ] || { echo "missing capture: $name" >&2; exit 1; }
done
echo "raw captures: $OUT"
python3 -I tool/screenshots/frame.py ios
