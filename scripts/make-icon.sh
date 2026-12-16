#!/bin/sh
# Draws the app icon with the app's own code and writes Sources/Merrylights/Resources/AppIcon.icns.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
xcodebuild -quiet -project Merrylights.xcodeproj -scheme Merrylights -configuration Debug -derivedDataPath .build/xcode build
.build/xcode/Build/Products/Debug/Merrylights.app/Contents/MacOS/Merrylights --icon "$work/icon.png"
mkdir "$work/AppIcon.iconset"
for size in 16 32 128 256 512; do
    sips -z $size $size "$work/icon.png" --out "$work/AppIcon.iconset/icon_${size}x${size}.png" >/dev/null
    double=$((size * 2))
    sips -z $double $double "$work/icon.png" --out "$work/AppIcon.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$work/AppIcon.iconset" -o Sources/Merrylights/Resources/AppIcon.icns
