#!/usr/bin/env bash
# Capture the App Store Connect screenshots on one simulator.
#
#   app-store/capture_screenshots.sh <simulator-udid> <out-dir> <app-path>
#
# <app-path> is a Debug simulator build (the launch-argument router in
# Views/DebugRouter.swift exists only in DEBUG). Every screen is opened by a
# launch argument, so a rerun gives the same pictures. Written 2026-12-01 for
# the first TestFlight upload; simulators used: iPhone 18 Pro and
# iPad Pro 13-inch (M5), both iOS 27.0.
set -euo pipefail

SIM="$1"
OUT="$2"
APP="$3"
APP_ID="Sibyx.monad-knowledge"

mkdir -p "$OUT"
xcrun simctl boot "$SIM" 2>/dev/null || true
xcrun simctl bootstatus "$SIM" -b >/dev/null
xcrun simctl uninstall "$SIM" "$APP_ID" 2>/dev/null || true
xcrun simctl install "$SIM" "$APP"
xcrun simctl status_bar "$SIM" override --time "9:41" --batteryState charged --batteryLevel 100 \
  --cellularMode active --cellularBars 4 --wifiBars 3 --operatorName ""
xcrun simctl ui "$SIM" appearance light
xcrun simctl ui "$SIM" content_size large

launch() {  # launch [args...]
  xcrun simctl terminate "$SIM" "$APP_ID" 2>/dev/null || true
  xcrun simctl launch "$SIM" "$APP_ID" "$@" >/dev/null
}

shot() {  # shot <name> [args...]
  local name="$1"; shift
  launch "$@"
  # The first frame after launch is the launch fade; wait it out, then take
  # the picture twice and keep the second.
  sleep 5
  xcrun simctl io "$SIM" screenshot "$OUT/$name.png" >/dev/null
  sleep 1
  xcrun simctl io "$SIM" screenshot "$OUT/$name.png" >/dev/null
}

# A few graded cards, so Today and Progress show a day of work rather than an
# empty state. Each launch grades one card Good (-DemoRecordReview).
for card in th-beh-01 th-beh-03 th-beh-05 th-beh-09 th-cnt-01 th-cnt-03 th-cnt-08 th-cnt-12; do
  launch -DemoRecordReview "$card"
  sleep 3
done

shot 01-today
shot 02-course        -DemoTab course
shot 03-figure-walk   -DemoGuideStep t5-alarm
shot 04-formula-build -DemoGuideStep t4-share
shot 05-widget        -DemoGuideStep t0-complex-number
shot 06-card          -DemoCards th-beh-09 -DemoReveal
shot 07-progress      -DemoTab progress
shot 08-decks         -DemoTab decks

xcrun simctl ui "$SIM" appearance dark
shot 09-dark          -DemoGuideStep t5-days-figure
xcrun simctl ui "$SIM" appearance light

xcrun simctl terminate "$SIM" "$APP_ID" 2>/dev/null || true
xcrun simctl status_bar "$SIM" clear
echo "-> $OUT"
