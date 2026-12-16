#!/bin/sh
# Runs every check: format, lint, folder dependencies, and the tests with a Debug build.
# scripts/mutation-tests.py takes too long for this and runs by hand.
set -eu
cd "$(dirname "$0")/.."
swift format lint --strict -r --configuration .swift-format Sources MerryCore/Sources MerryCore/Tests Tests
swiftlint --strict --quiet
python3 scripts/feature-dependencies.py
python3 -m unittest discover -s scripts/tests
scripts/core-coverage.py
app_tests() {
    xcodebuild -project Merrylights.xcodeproj -scheme Merrylights -configuration Debug \
        -destination 'platform=macOS,arch=arm64' -derivedDataPath .build/xcode \
        -enableCodeCoverage NO "$@"
}
app_tests -quiet build-for-testing
# With -quiet, xcodebuild names the failed tests but not the reasons.
log=.build/app-tests.log
app_tests test-without-building >"$log" 2>&1 || {
    grep -E '✘|↳|^Merrylights/.*Fatal error' "$log" | awk '!seen[$0]++'
    echo "The app's tests failed. $log has everything." >&2
    exit 1
}
grep 'Test run with' "$log"
echo "All checks passed."
