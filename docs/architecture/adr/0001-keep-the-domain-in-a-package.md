# 0001: keep the domain in a package

## Status

Proposed

## Date

2026-12-16

## Context

The app is mostly drawing, and drawing is hard to test. The rules under it, such as where charms hang, when a light is on and when a surprise is due, are easy to test once they don't need a window. Time Tracker splits its Swift code the same way, into `TrackerClient` and the app.

## Decision

- The local package `MerryCore` holds the domain types, the rules and the observable stores. It imports neither SwiftUI nor AppKit.
- The app target holds views, drawing and the adapters for macOS.
- The package defines a protocol for everything it needs from macOS. The app implements it.
- Both targets split their code by feature.

## Consequences

- `swift test` runs the domain tests in about two seconds, without an app or a screen.
- A feature often has a folder in both targets, one for its rules and one for its looks.
- Types the app uses have to be public.
