#!/bin/bash
# Build, run the UI tests in parallel on three simulators, and export screenshots.
# Usage: tools/ui_test.sh <new output folder>
set -uo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
out="${1:?give a new folder for results}"
mkdir -p "$out"
common=(-project Common.xcodeproj -scheme Common -derivedDataPath build)
xcodebuild build-for-testing "${common[@]}" -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO > "$out/build.log" 2>&1 \
  || { grep -E "error:" "$out/build.log" | sort -u; exit 1; }
run() {
  xcodebuild test-without-building "${common[@]}" -destination "platform=iOS Simulator,name=$1" \
    -resultBundlePath "$out/$2.xcresult" -only-testing:"CommonUITests/RoundTests/$2" > "$out/$2.log" 2>&1
  local status=$?
  grep -E "Tests.swift.*error:|Test Case.*(passed|failed)" "$out/$2.log"
  xcrun xcresulttool export attachments --path "$out/$2.xcresult" --output-path "$out/$2" > /dev/null 2>&1
  return $status
}
run "iPhone 17" testDailyRoundFromStartToSummary & first=$!
run "iPhone 17e" testEveryAnswerFormat & second=$!
run "iPhone Air" testTopicPages & third=$!
wait $first; a=$?
wait $second; b=$?
wait $third; c=$?
exit $((a || b || c))
