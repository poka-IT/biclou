#!/bin/sh
# Screenshots of the website and of the stores, from the repository root:
#
#   tool/screenshots/capture.sh [device]        (default: emulator-5554)
#
# Runs integration_test/screenshots_test.dart (fictional data, real map
# tiles) on an Android emulator in SystemUI demo mode: clock 08:41, full
# battery and signal, no notification icon. The app prints
# `BICLOU-SHOT <name>` when a screen is ready, and this script captures the
# whole screen, status bar included; `BICLOU-SHADE <name>` captures the
# notification shade instead (ride notifications, checked by eye only).
#
# Raw captures land in build/screenshots/. Then:
# - ../biclou-website/src/assets/screens/<name>.png, compressed (pngquant,
#   oxipng): the website's own repository, cloned next to this one, or the
#   one BICLOU_WEBSITE names; skipped when it is not there;
# - fastlane/metadata/android/fr-FR/images/phoneScreenshots/<n>.jpg, the
#   store set in display order (JPEG, no alpha, as Google Play asks).
#
# keys.json at the root gives the CARTO tiles, as for `flutter run`.
# Needs adb, fvm, pngquant, oxipng and magick (ImageMagick).
set -eu

cd "$(dirname "$0")/../.."
DEVICE=${1:-emulator-5554}
ADB=${ADB:-$HOME/Library/Android/sdk/platform-tools/adb}
APP=legal.p2p.biclou
OUT=build/screenshots
SITE=${BICLOU_WEBSITE:-../biclou-website}/src/assets/screens
PLAY=fastlane/metadata/android/fr-FR/images/phoneScreenshots
SITE_SHOTS="carte carte-clair station itineraire liberer trajet fin-trajet ami ville"
PLAY_SHOTS="carte station itineraire liberer trajet fin-trajet ami carte-clair"

adb() { "$ADB" -s "$DEVICE" "$@"; }
demo() { adb shell am broadcast -a com.android.systemui.demo -e command "$@" > /dev/null; }

mkdir -p "$OUT"
rm -f "$OUT"/*.png

adb shell settings put global sysui_demo_allowed 1
demo enter
demo clock -e hhmm 0841
demo battery -e level 100 -e plugged false
demo network -e wifi show -e level 4 -e fully true
demo network -e mobile hide
demo notifications -e visible false

# The app's markers come through logcat; a FIFO keeps both readers killable.
FIFO=$(mktemp -u)
mkfifo "$FIFO"
adb logcat -c
adb logcat -v raw -s flutter:I > "$FIFO" &
LOGCAT=$!

watch_markers() {
  granted=no
  while IFS= read -r line; do
    case $line in
      *BICLOU-SHOT\ *)
        name=${line##*BICLOU-SHOT }
        adb exec-out screencap -p > "$OUT/$name.png"
        echo "capture: $name"
        if [ $granted = no ]; then
          # The ride notifications of the last step need the permission;
          # the app is installed by now.
          adb shell pm grant $APP android.permission.POST_NOTIFICATIONS || true
          granted=yes
        fi
        ;;
      *BICLOU-SHADE\ *)
        name=${line##*BICLOU-SHADE }
        adb shell dumpsys package $APP | grep -m 1 'POST_NOTIFICATIONS: granted' || true
        adb shell cmd statusbar expand-notifications
        sleep 2
        adb exec-out screencap -p > "$OUT/$name.png"
        adb shell cmd statusbar collapse
        echo "capture: $name (notification shade)"
        ;;
      *BICLOU-MISSING* | *BICLOU-ALERT* | *BICLOU-CLOCK*) echo "$line" ;;
    esac
  done
}
watch_markers < "$FIFO" &
WATCH=$!

finish() {
  kill $LOGCAT $WATCH 2> /dev/null || true
  rm -f "$FIFO"
  demo exit || true
}
trap finish EXIT

KEYS=
[ -f keys.json ] && KEYS=--dart-define-from-file=keys.json
# --keep-app-running: without it, `flutter drive` uninstalls the app at
# the end, and with it whatever account the device had signed in.
${FLUTTER:-fvm flutter} drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/screenshots_test.dart \
  --keep-app-running \
  -d "$DEVICE" $KEYS
adb shell am force-stop $APP

for name in $SITE_SHOTS; do
  [ -f "$OUT/$name.png" ] || { echo "missing capture: $name" >&2; exit 1; }
done

if [ -d "$SITE" ]; then
  for name in $SITE_SHOTS; do
    pngquant --quality=88-100 --skip-if-larger --force --output "$SITE/$name.png" "$OUT/$name.png" \
      || cp "$OUT/$name.png" "$SITE/$name.png"
    oxipng --quiet -o 3 --strip safe "$SITE/$name.png"
  done
  echo "website: $SITE"
else
  echo "no website repository at $SITE: website captures skipped" >&2
fi

rm -f "$PLAY"/*.jpg "$PLAY"/*.png
n=1
for name in $PLAY_SHOTS; do
  magick "$OUT/$name.png" -alpha off -quality 90 "$PLAY/$n.jpg"
  n=$((n + 1))
done
echo "stores: $PLAY"
