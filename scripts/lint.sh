#!/bin/sh
# Checks the format and the lint rules of the given Swift files, or of every Swift file without arguments.
# scripts/check.sh and the pre-commit hook in lefthook.yml both run it.
set -eu
cd "$(dirname "$0")/.."
if [ "$#" -eq 0 ]; then
    swift format lint --strict -r --configuration .swift-format Sources MerryCore/Sources MerryCore/Tests MerryCore/Package.swift Tests
    swiftlint --strict --quiet
else
    swift format lint --strict --configuration .swift-format "$@"
    swiftlint lint --strict --quiet --force-exclude "$@"
fi
