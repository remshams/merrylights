import AppKit
import Carbon.HIToolbox
import MerryCore
import SwiftUI

/// A button that shows a shortcut and records the next keys the user presses with at least two of ⌃, ⌥ and ⌘. Escape
/// cancels.
struct ShortcutRecorder: View {
    @Binding var shortcut: Shortcut
    /// True while the button waits for keys.
    @Binding var isRecording: Bool
    @State private var monitor: Any?

    var body: some View {
        Button(isRecording ? "Press the keys…" : shortcut.name) {
            if isRecording { stop() } else { record() }
        }
        .monospaced(!isRecording)
        .accessibilityHint(
            isRecording
                ? "Press a key with at least two of Control, Option and Command. Escape cancels." : "Records new keys."
        )
        .onDisappear(perform: stop)
        // The monitor only sees keys while the app is in front, so recording would never end in another app.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in stop() }
    }

    private func record() {
        isRecording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if Int(event.keyCode) == kVK_Escape {
                stop()
            } else if let recorded = Self.shortcut(of: event) {
                shortcut = recorded
                stop()
            }
            // Swallow every key while recording, so the keys don't also type or trigger a menu.
            return nil
        }
    }

    private func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        isRecording = false
    }

    private static func shortcut(of event: NSEvent) -> Shortcut? {
        guard let key = name(of: event) else { return nil }
        return Shortcut(keyCode: Int(event.keyCode), key: key, modifiers: Shortcut.Modifiers(event.modifierFlags))
    }

    private static let keyNames: [Int: String] = [
        kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫", kVK_ForwardDelete: "⌦",
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6",
        kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
    ]

    /// What the key shows, or nil for a key without a name, such as a modifier on its own.
    private static func name(of event: NSEvent) -> String? {
        if let name = keyNames[Int(event.keyCode)] { return name }
        // Without modifiers, so ⌥G shows G and not ©, and ⇧1 shows 1. macOS gives keys like F13 private characters.
        guard let characters = event.characters(byApplyingModifiers: [])?.uppercased(), characters.count == 1,
            characters.unicodeScalars.allSatisfy({
                !CharacterSet.controlCharacters.contains($0) && !(0xE000...0xF8FF).contains($0.value)
            })
        else { return nil }
        return characters
    }
}

extension Shortcut.Modifiers {
    /// The modifier keys among AppKit's flags.
    init(_ flags: NSEvent.ModifierFlags) {
        self = []
        if flags.contains(.control) { insert(.control) }
        if flags.contains(.option) { insert(.option) }
        if flags.contains(.shift) { insert(.shift) }
        if flags.contains(.command) { insert(.command) }
    }
}
