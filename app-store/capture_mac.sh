#!/usr/bin/env bash
# Capture the Mac App Store screenshots (2880 x 1800) without Screen Recording.
#
#   app-store/capture_mac.sh <out-dir> <derived-data-dir>
#
# Builds a Debug Mac Catalyst copy under its own bundle id
# (Sibyx.monad-knowledge.screenshots), ad-hoc signed and without entitlements,
# so it reads neither the real app's data nor its Keychain token and cannot
# sync. Each screen is one launch with `-DemoSnapshot <png>`
# (Views/DebugRouter.swift): the app fixes its window at 1440 x 900 points,
# draws it at scale 2 and quits. The window follows the Mac's light or dark
# appearance. Written 2026-12-01.
set -euo pipefail

OUT="$1"
DD="$2"
HERE="$(cd "$(dirname "$0")/.." && pwd)"

xcodebuild -project "$HERE/MonadDefense.xcodeproj" -scheme MonadDefense \
  -destination "platform=macOS,variant=Mac Catalyst,arch=arm64" -derivedDataPath "$DD" build -quiet \
  MONAD_BUNDLE_ID=Sibyx.monad-knowledge.screenshots CODE_SIGN_ENTITLEMENTS= CODE_SIGN_STYLE=Manual \
  "CODE_SIGN_IDENTITY[sdk=macosx*]=-" CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= MONAD_DEVELOPMENT_TEAM=
BIN="$DD/Build/Products/Debug-maccatalyst/MonadDefense.app/Contents/MacOS/MonadDefense"
mkdir -p "$OUT"
SEED="$(mktemp -d)"

# The same graded cards as on the simulators, so Today and Progress are not empty.
for card in th-beh-01 th-beh-03 th-beh-05 th-beh-09 th-cnt-01 th-cnt-03 th-cnt-08 th-cnt-12; do
  "$BIN" -DemoRecordReview "$card" -DemoSnapshot "$SEED/seed.png"
done

"$BIN" -DemoSnapshot "$OUT/01-today.png"
"$BIN" -DemoTab course -DemoSnapshot "$OUT/02-course.png"
"$BIN" -DemoGuideStep t5-alarm -DemoSnapshot "$OUT/03-figure-walk.png"
"$BIN" -DemoGuideStep t4-share -DemoSnapshot "$OUT/04-formula-build.png"
"$BIN" -DemoGuideStep t0-complex-number -DemoSnapshot "$OUT/05-widget.png"
"$BIN" -DemoCards th-beh-09 -DemoReveal -DemoSnapshot "$OUT/06-card.png"
"$BIN" -DemoTab progress -DemoSnapshot "$OUT/07-progress.png"
"$BIN" -DemoTab decks -DemoSnapshot "$OUT/08-decks.png"
"$BIN" -DemoGuideStep t5-days-figure -DemoSnapshot "$OUT/09-whole-days.png"
echo "-> $OUT"
