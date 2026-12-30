#!/bin/bash
# Records the demo video: runs UITests/DemoTour.swift in a dedicated Simulator while recording the
# screen, then adds captions. Output: docs/card-locker-demo.mp4 (or $1).
#   make demo-video
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$PWD
OUT=${1:-$ROOT/docs/card-locker-demo.mp4}
WORK=${WORK:-/tmp/card-locker-demo}
SIM_NAME="Card Locker Demo"
SIM_TYPE=${SIM_TYPE:-iPhone 18 Pro}
# COMPOSE_ONLY=1 redoes the captions and the final video from the last recording in $WORK.
if [ -z "${COMPOSE_ONLY:-}" ]; then
rm -rf "$WORK" && mkdir -p "$WORK/captions" "$(dirname "$OUT")"

echo "• card pictures"
swift scripts/demo_cards.swift "$WORK/cards" >/dev/null

echo "• simulator"
SIM=$(xcrun simctl list devices | grep "$SIM_NAME (" | head -1 | grep -oE '[0-9A-F-]{36}' || true)
if [ -z "$SIM" ]; then
  SIM=$(xcrun simctl create "$SIM_NAME" "$SIM_TYPE")
fi
xcrun simctl shutdown "$SIM" 2>/dev/null || true
xcrun simctl erase "$SIM"
xcrun simctl boot "$SIM"
xcrun simctl bootstatus "$SIM" -b >/dev/null
xcrun simctl status_bar "$SIM" override --time 9:41 --dataNetwork wifi --wifiBars 3 --cellularBars 4 \
  --batteryState charged --batteryLevel 100
# enroll Face ID
xcrun simctl spawn "$SIM" notifyutil -s com.apple.BiometricKit.enrollmentChanged 1
xcrun simctl spawn "$SIM" notifyutil -p com.apple.BiometricKit.enrollmentChanged
# the card to import, newest last = back
xcrun simctl addmedia "$SIM" "$WORK/cards/bayside-front.png"
sleep 2
xcrun simctl addmedia "$SIM" "$WORK/cards/bayside-back.png"
sleep 3

echo "• build"
xcodebuild -project CardLocker.xcodeproj -scheme CardLocker -destination "id=$SIM" \
  -derivedDataPath "$WORK/build" build-for-testing -quiet 2>&1 | grep -v "appintents" || true

echo "• record"
xcrun simctl io "$SIM" recordVideo --codec=h264 --force "$WORK/raw.mov" 2>"$WORK/record.log" &
REC=$!
sleep 2
# approve every Face ID prompt
( while true; do xcrun simctl spawn "$SIM" notifyutil -p com.apple.BiometricKit_Sim.pearl.match >/dev/null 2>&1; sleep 1; done ) &
FACE=$!
trap 'kill $FACE 2>/dev/null || true' EXIT

TEST_RUNNER_DEMO_ASSETS="$WORK/cards" xcodebuild -project CardLocker.xcodeproj -scheme CardLocker \
  -destination "id=$SIM" -derivedDataPath "$WORK/build" test-without-building \
  -only-testing:CardLockerUITests/DemoTour/testDemoTour > "$WORK/test.log" 2>&1 && STATUS=0 || STATUS=$?
kill $FACE 2>/dev/null || true
kill -INT $REC
wait $REC 2>/dev/null || true
if [ $STATUS -ne 0 ]; then
  grep -E "error|Missing|failed" "$WORK/test.log" | head -20
  echo "UI test failed: see $WORK/test.log"; exit 1
fi

fi # COMPOSE_ONLY

echo "• captions"
# Sync captions to the video by the moment the white PIN screen gives way to the cards and the
# "Unlock with Face ID?" prompt, which is when the test logs its "Turn on Face ID" caption.
# (The recorder's "Recording started" message reaches its log too late to serve as time zero.)
ffmpeg -hide_banner -i "$WORK/raw.mov" -t 90 \
  -vf "fps=4,signalstats,metadata=print:key=lavfi.signalstats.YAVG:file=$WORK/yavg.txt" -f null - 2>/dev/null
python3 - "$WORK" <<'PY'
import re, sys, pathlib, subprocess
work = pathlib.Path(sys.argv[1])
caps = []
for line in (work / "test.log").read_text().splitlines():
    m = re.search(r"CAPTION\|([\d.]+)\|(.*)$", line)
    if m and (not caps or caps[-1][1] != m.group(2)):
        caps.append((float(m.group(1)), m.group(2)))
setup, prompt, t = None, None, None
for line in (work / "yavg.txt").read_text().splitlines():
    if "pts_time" in line:
        t = float(line.split("pts_time:")[1])
    elif "YAVG" in line and t is not None and t > 2:
        luma = float(line.split("=")[1])
        if setup is None and luma > 215:
            setup = t
        elif setup is not None and luma < 190:
            prompt = t
            break
assert setup is not None, "setup screen not found in the recording"
assert prompt is not None, "Face ID prompt not found in the recording"
face_id = next(c for c, text in caps if text.startswith("Turn on Face ID"))
raw_duration = float(subprocess.check_output(
    ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(work / "raw.mov")]))
first = prompt - (face_id - caps[0][0])  # first caption, in recording time
start = max(setup, first) - 0.5  # open on the app, not the home screen or its blank launch screen
stop = raw_duration - 1.0
(work / "captions.tsv").write_text("".join(f"{i}\t{t}\n" for i, (_, t) in enumerate(caps)))
times = [c - caps[0][0] + first - start for c, _ in caps] + [stop - start]
times[0] = 0.0
times[1] = max(times[1], 2.5)  # the title caption gets the opening seconds
spans = [f"{i} {times[i]:.2f} {times[i + 1]:.2f}" for i in range(len(caps))]
(work / "spans.txt").write_text("\n".join(spans) + "\n")
(work / "trim.txt").write_text(f"{start:.2f} {stop - start:.2f}\n")
PY
swift scripts/captions.swift "$WORK/captions.tsv" "$WORK/captions"

echo "• compose"
read TRIM_START DURATION < "$WORK/trim.txt"
INPUTS=(-ss "$TRIM_START" -t "$DURATION" -i "$WORK/raw.mov")
FILTER="color=c=0x0E1217:s=1080x1920:d=${DURATION}[bg];[0:v]fps=30,setpts=PTS-STARTPTS,scale=-2:1560[ph];[bg][ph]overlay=(W-w)/2:50:shortest=1[v0]"
n=0
while read -r i a b; do
  INPUTS+=(-i "$WORK/captions/caption-$i.png")
  n=$((n + 1))
  FILTER="$FILTER;[v$((n - 1))][$n:v]overlay=0:1610:enable='between(t,$a,$b)'[v$n]"
done < "$WORK/spans.txt"
ffmpeg -hide_banner -loglevel error -y "${INPUTS[@]}" -filter_complex "$FILTER" -map "[v$n]" \
  -c:v libx264 -preset slow -crf 23 -pix_fmt yuv420p -r 30 -movflags +faststart "$OUT"
echo "wrote $OUT ($(du -h "$OUT" | cut -f1), ${DURATION}s)"
