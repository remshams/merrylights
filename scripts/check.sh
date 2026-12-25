#!/bin/sh
# Runs every check: the length of AGENTS.md, format, lint, folder dependencies, unused code, names in the docs, the
# architecture page, and the tests with a Debug build.
# scripts/mutation-tests.py takes too long for this. GitHub runs it every night.
# When a check besides doc-references.py starts to read the README or its images, change changes_only_the_readme in
# scripts/mac-checks.py too. It skips this script for them.
set -eu
cd "$(dirname "$0")/.."
test "$(wc -w < AGENTS.md)" -lt 500 || {
    echo "AGENTS.md has 500 words or more, and every agent session loads it. Turn a rule into a check whose message" \
        "names the fix, or remove what agents don't need or can find in the code." >&2
    exit 1
}
scripts/lint.sh
python3 scripts/feature-dependencies.py
python3 scripts/unused-code.py
python3 scripts/doc-references.py
python3 scripts/architecture-page.py
python3 -m unittest discover -s scripts/tests
scripts/core-coverage.py
# The end-to-end tests run every night, but a change that breaks their build shows up here.
xcodebuild -project Merrylights.xcodeproj -scheme MerrylightsUITests -configuration DebugEndToEnd \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath .build/xcode -quiet build-for-testing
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
