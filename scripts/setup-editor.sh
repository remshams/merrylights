#!/bin/sh
# Sets up a checkout for sourcekit-lsp, the language server of editors such as Zed. Run it once per clone or worktree,
# and again after adding a target.
# sourcekit-lsp can't read Merrylights.xcodeproj, and xcode-build-server reads the compiler flags from Xcode's build
# logs instead. The script builds every target and its tests in Debug, collects their flags in .compile and writes
# buildServer.json, which tells sourcekit-lsp to ask xcode-build-server. The app's schemes don't build MerryCoreTests,
# so the package is built on its own.
# The builds go to their own folder. The end-to-end tests build into .build/xcode in another configuration, and the
# editor finds no MerryCore symbols with their flags. The folder starts empty each time, because a build logs only
# what it compiled and xcodebuild deletes old logs.
set -eu
cd "$(dirname "$0")/.."
command -v xcode-build-server >/dev/null || {
    echo "Install xcode-build-server first: brew install xcode-build-server" >&2
    exit 1
}
derived="$PWD/.build/editor"
rm -rf "$derived" .compile
build() {
    xcodebuild -quiet -configuration Debug -destination 'platform=macOS,arch=arm64,variant=macos' \
        -derivedDataPath "$derived" "$@" build-for-testing
}
(cd MerryCore && build -scheme MerryCore)
build -project Merrylights.xcodeproj -scheme MerrylightsUITests
build -project Merrylights.xcodeproj -scheme Merrylights
for log in "$derived"/Logs/Build/*.xcactivitylog; do
    output=$(xcode-build-server parse --append --xcactivitylog "$log" 2>&1) || {
        printf 'xcode-build-server could not parse %s:\n%s\n' "$log" "$output" >&2
        exit 1
    }
done
echo "Restart the language server in your editor."
