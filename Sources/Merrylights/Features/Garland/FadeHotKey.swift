import AppKit
import Carbon.HIToolbox
import MerryCore
import Observation

/// Tells `GarlandStore` when the user presses and releases the fade shortcut, in any app. A Carbon hot key reports
/// both, with their times, and needs no privacy permission, unlike watching every key.
final class FadeHotKey {
    private weak var garland: GarlandStore?
    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?
    /// What `hotKey` listens for. Nil while the user records new keys, so the old ones reach the recorder.
    private var registered: Shortcut?
    /// "MLFD" tells the fade shortcut apart from any other hot key of the app.
    private static let hotKeyID = EventHotKeyID(signature: 0x4D_4C_46_44, id: 1)

    /// Listens for the store's shortcut from now on, and again each time the user records another one.
    func start(_ garland: GarlandStore) {
        self.garland = garland
        installHandler()
        Task { [weak self] in
            // This fires for every change of the garland's settings, so it registers only when the keys change.
            let shortcuts = Observations { garland.isRecordingFadeShortcut ? nil : garland.fadeShortcut }
            for await shortcut in shortcuts {
                guard let self else { return }
                if shortcut != registered { register(shortcut) }
            }
        }
    }

    /// Ends a hold once the shortcut's modifier keys are up. Carbon can miss the release, for example when the screen
    /// locks while the keys are down, and a frame can see the keys up before the release arrives. The release that
    /// comes later changes nothing. Call it before reading the switch. It writes only when a hold ends, so the views
    /// that show the switch don't redraw every frame.
    func noticeModifiers() {
        guard let garland, garland.fadeSwitch.isHeld, let registered,
            !Shortcut.Modifiers(NSEvent.modifierFlags).isSuperset(of: registered.modifiers)
        else { return }
        // The same clock as the time of Carbon's events.
        garland.fadeSwitch.release(at: GetCurrentEventTime())
    }

    /// The handler holds this object without retaining it, so both go before it does.
    isolated deinit {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let handler { RemoveEventHandler(handler) }
    }

    private func installHandler() {
        let events = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased)),
        ]
        // Carbon calls a C function, so `self` travels as a raw pointer. `deinit` removes the handler.
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, context in
                var id = EventHotKeyID()
                guard let event, let context,
                    GetEventParameter(
                        event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                        MemoryLayout<EventHotKeyID>.size, nil, &id) == noErr,
                    id.signature == FadeHotKey.hotKeyID.signature, id.id == FadeHotKey.hotKeyID.id
                else { return OSStatus(eventNotHandledErr) }
                let isPressed = GetEventKind(event) == UInt32(kEventHotKeyPressed)
                // Seconds since the Mac started, which only move forward.
                let time = GetEventTime(event)
                MainActor.assumeIsolated {
                    guard let garland = Unmanaged<FadeHotKey>.fromOpaque(context).takeUnretainedValue().garland
                    else { return }
                    if isPressed {
                        garland.pressFadeShortcut(at: time)
                    } else {
                        garland.fadeSwitch.release(at: time)
                    }
                }
                return noErr
            }, events.count, events, Unmanaged.passUnretained(self).toOpaque(), &handler)
    }

    private func register(_ shortcut: Shortcut?) {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        hotKey = nil
        registered = shortcut
        // Recording new keys ends a lock, even when the user cancels and keeps the old ones.
        garland?.fadeSwitch = FadeSwitch()
        garland?.isFadeShortcutTaken = false
        guard let shortcut else { return }
        let status = RegisterEventHotKey(
            UInt32(shortcut.keyCode), Self.carbonModifiers(shortcut.modifiers), Self.hotKeyID,
            GetApplicationEventTarget(), 0,
            &hotKey)
        garland?.isFadeShortcutTaken = status != noErr
    }

    private static func carbonModifiers(_ modifiers: Shortcut.Modifiers) -> UInt32 {
        let bits: [(Shortcut.Modifiers, Int)] = [
            (.control, controlKey), (.option, optionKey), (.shift, shiftKey), (.command, cmdKey),
        ]
        return bits.reduce(0) { modifiers.contains($1.0) ? $0 | UInt32($1.1) : $0 }
    }
}
