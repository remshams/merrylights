#!/bin/sh
# Runs every check: format, lint, folder dependencies, tests and a Debug build.
set -eu
cd "$(dirname "$0")/.."
swift format lint --strict -r --configuration .swift-format Sources MerryCore/Sources MerryCore/Tests
swiftlint --strict --quiet
python3 scripts/feature-dependencies.py
python3 -m unittest discover -s scripts/tests
swift test --quiet --package-path MerryCore
xcodebuild -quiet -project Merrylights.xcodeproj -scheme Merrylights -configuration Debug \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath .build/xcode build
echo "All checks passed."
