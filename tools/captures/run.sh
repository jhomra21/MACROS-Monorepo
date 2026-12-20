#!/bin/sh
# Usage: tools/captures/run.sh <spec.json> <out-dir> <udid> [kind...]   kinds: SavedMeal MealPhoto LabelScan TodayRings (default all)
# The caller must hold /tmp/macros-sim-locks/<udid> and must not pass the owner's simulator.
set -eu
SPEC=$(cd "$(dirname "$1")" && pwd)/$(basename "$1"); OUT=$2; UDID=$3; shift 3
[ "$UDID" != "9843E820-3A2A-4599-9206-D224B3035A47" ] || { echo "owner simulator refused" >&2; exit 2; }
[ -d "/tmp/macros-sim-locks/$UDID" ] || { echo "acquire the simulator lock first" >&2; exit 2; }
mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
ROOT=$(cd "$(dirname "$0")/../.." && pwd); cd "$ROOT"
[ $# -gt 0 ] || set -- SavedMeal MealPhoto LabelScan TodayRings
ONLY=""; for k in "$@"; do ONLY="$ONLY -only-testing:cal-macro-trackerUITests/TikTokCaptureUITests/test$k"; done
xcrun simctl bootstatus "$UDID" -b >/dev/null
TEST_RUNNER_MACROS_CAPTURE_SPEC="$SPEC" TEST_RUNNER_MACROS_CAPTURE_OUT="$OUT" xcodebuild \
  -project cal-macro-tracker.xcodeproj -scheme cal-macro-trackerUITests \
  -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath build/captures-dd \
  -collect-test-diagnostics never -parallel-testing-enabled NO -test-timeouts-enabled YES \
  -default-test-execution-time-allowance 60 -maximum-test-execution-time-allowance 120 $ONLY test
