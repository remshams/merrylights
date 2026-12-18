#!/bin/sh
# Sets up a checkout for sourcekit-lsp, the language server of editors such as Zed. Run it once per clone or worktree,
# and again after adding a target.
# sourcekit-lsp can't read Merrylights.xcodeproj, and xcode-build-server reads the compiler flags from Xcode's build
# logs instead. The script builds every target and its tests in Debug, collects their flags in .compile and writes
# buildServer.json, which tells sourcekit-lsp to ask xcode-build-server. The app's schemes don't build MerryCoreTests,
# so the package is built on its own.
# The builds go to their own folder. The end-to-end tests build into .build/xcode in another configuration, and the
# editor finds no MerryCore symbols with their flags.
set -eu
cd "$(dirname "$0")/.."
command -v xcode-build-server >/dev/null || {
    echo "Install xcode-build-server first: brew install xcode-build-server" >&2
    exit 1
}
derived="$PWD/.build/editor"
build() {
    xcodebuild -quiet -configuration Debug -destination 'platform=macOS,arch=arm64' -derivedDataPath "$derived" \
        "$@" build-for-testing
}
(cd MerryCore && build -scheme MerryCore)
build -project Merrylights.xcodeproj -scheme MerrylightsUITests
build -project Merrylights.xcodeproj -scheme Merrylights
# A build logs only what it compiled, so every log counts. The oldest go first, so a file keeps its newest flags.
rm -f .compile
for log in $(cd "$derived/Logs/Build" && ls -tr -- *.xcactivitylog); do
    xcode-build-server parse --append --xcactivitylog "$derived/Logs/Build/$log" >/dev/null 2>&1
done
echo "Restart the language server in your editor."
