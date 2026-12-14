#!/bin/sh
# Video of the ride's foreground service, asked by Google Play with the
# declaration of FOREGROUND_SERVICE_SPECIAL_USE, from the repository root:
#
#   tool/screenshots/record_fgs.sh [device]     (default: emulator-5554)
#
# Runs integration_test/foreground_service_video_test.dart (fictional
# data, real notifications) on an Android emulator in SystemUI demo mode
# (clock at the device's time, full battery and signal) and films the
# screen with screenrecord: the ride screen, Home, the notification shade
# with the ride in progress, then the bike docked: the end of ride
# notification shows and the ride one goes. The test prints
# `BICLOU-FGS <step>` and this script does the step.
#
# Output in /tmp/biclou-fgs/, or the directory BICLOU_FGS_OUT names:
# - raw/screenrecord.mp4: the recording as the device wrote it;
# - foreground-service.mp4: 720 x 1600, 30 frames per second, H.264;
# - timeline.txt: the second of each step in the video;
# - frames/: one image per state (ride screen, ride notification, end
#   notification banner, end notification in the shade).
#
# The notification permission is granted to the installed app first: on a
# device where the app is not installed yet, the system asks at the first
# ride, before the recording starts.
#
# keys.json at the root gives the CARTO tiles, as for `flutter run`.
# Needs adb, fvm and ffmpeg.
set -eu

[ -f integration_test/foreground_service_video_test.dart ] || {
  echo "run from the repository root" >&2
  exit 1
}
DEVICE=${1:-emulator-5554}
ADB=${ADB:-$HOME/Library/Android/sdk/platform-tools/adb}
APP=legal.p2p.biclou
OUT=${BICLOU_FGS_OUT:-/tmp/biclou-fgs}
ON_DEVICE=/data/local/tmp/biclou-fgs.mp4

adb() { "$ADB" -s "$DEVICE" "$@"; }
demo() { adb shell am broadcast -a com.android.systemui.demo -e command "$@" > /dev/null; }

mkdir -p "$OUT/raw" "$OUT/frames"

adb shell pm grant $APP android.permission.POST_NOTIFICATIONS || true

adb shell settings put global sysui_demo_allowed 1
demo enter
demo clock -e hhmm "$(adb shell date +%H%M | tr -d '\r')"
demo battery -e level 100 -e plugged false
demo network -e wifi show -e level 4 -e fully true
demo network -e mobile hide
demo notifications -e visible true

# The steps come through logcat; a FIFO keeps both readers killable.
FIFO=$(mktemp -u)
mkfifo "$FIFO"
adb logcat -c
adb logcat -v raw -s flutter:I > "$FIFO" &
LOGCAT=$!

# Second of [step] in the video, from the start of the recording.
mark() {
  echo "$(($(date +%s) - start)) $1" >> "$OUT/timeline.txt"
  echo "step: $1"
}

watch_steps() {
  start=$(date +%s)
  while IFS= read -r line; do
    case $line in
      *BICLOU-FGS\ record*)
        adb shell screenrecord --bit-rate 8000000 --time-limit 170 $ON_DEVICE &
        start=$(date +%s)
        : > "$OUT/timeline.txt"
        mark record
        ;;
      *BICLOU-FGS\ home*)
        adb shell input keyevent KEYCODE_HOME
        mark home
        ;;
      *BICLOU-FGS\ shade*)
        adb shell cmd statusbar expand-notifications
        mark shade
        ;;
      *BICLOU-FGS\ collapse*)
        adb shell cmd statusbar collapse
        mark collapse
        ;;
      *BICLOU-FGS\ docked*) mark docked ;;
      *BICLOU-FGS\ stop*)
        mark stop
        # On SIGINT, screenrecord writes the end of its file.
        adb shell pkill -INT screenrecord || true
        sleep 1
        adb shell cmd statusbar collapse
        # The test ends in front: the binding draws frames after its body.
        adb shell am start -a android.intent.action.MAIN \
          -c android.intent.category.LAUNCHER -n $APP/.MainActivity > /dev/null
        ;;
      *BICLOU-FGS\ * | *BICLOU-MISSING* | *BICLOU-ALERT*) echo "$line" ;;
    esac
  done
}
watch_steps < "$FIFO" &
WATCH=$!

finish() {
  kill $LOGCAT $WATCH 2> /dev/null || true
  rm -f "$FIFO"
  adb shell pkill -INT screenrecord 2> /dev/null || true
  demo exit || true
}
trap finish EXIT

# --keep-app-running: without it, `flutter drive` uninstalls the app at
# the end, and with it whatever account the device had signed in.
if [ -f keys.json ]; then
  fvm flutter drive \
    --driver=test_driver/integration_test.dart \
    --target=integration_test/foreground_service_video_test.dart \
    --keep-app-running \
    -d "$DEVICE" --dart-define-from-file=keys.json
else
  fvm flutter drive \
    --driver=test_driver/integration_test.dart \
    --target=integration_test/foreground_service_video_test.dart \
    --keep-app-running \
    -d "$DEVICE"
fi
adb shell am force-stop $APP

while adb shell pidof screenrecord > /dev/null; do sleep 1; done
adb pull $ON_DEVICE "$OUT/raw/screenrecord.mp4"
adb shell rm $ON_DEVICE

# screenrecord writes a frame only when the screen changes: its file ends
# at the last change, the shade opened. The last frame is held up to the
# stop, as the screen held it.
STOP=$(awk '$2 == "stop" { print $1; exit }' "$OUT/timeline.txt")
ffmpeg -y -loglevel error -i "$OUT/raw/screenrecord.mp4" \
  -vf fps=30,tpad=stop_mode=clone:stop_duration=60,scale=720:-2 -t "$STOP" \
  -c:v libx264 -preset slow -crf 20 -pix_fmt yuv420p \
  -movflags +faststart -an "$OUT/foreground-service.mp4"

# One image per state, from the middle of each.
frame() {
  ffmpeg -y -loglevel error -ss "$2" -i "$OUT/foreground-service.mp4" -frames:v 1 "$OUT/frames/$1.png"
  [ -s "$OUT/frames/$1.png" ] || {
    echo "no frame at ${2}s" >&2
    exit 1
  }
  echo "frame: $OUT/frames/$1.png at ${2}s"
}
frame 1-ride-screen "$(awk '$2 == "home" { print $1 - 3; exit }' "$OUT/timeline.txt")"
frame 2-ride-notification "$(awk '$2 == "shade" { print $1 + 5; exit }' "$OUT/timeline.txt")"
frame 3-docked-banner "$(awk '$2 == "docked" { print $1 + 3; exit }' "$OUT/timeline.txt")"
frame 4-docked-notification "$(awk '$2 == "stop" { print $1 - 3; exit }' "$OUT/timeline.txt")"

cat "$OUT/timeline.txt"
echo "video: $OUT/foreground-service.mp4, $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT/foreground-service.mp4") s"
