import Carbon.HIToolbox
import MerryCore
import Observation

/// Tells whether the user holds the fade shortcut, in any app. A Carbon hot key reports both the press and the
/// release and needs no privacy permission, unlike watching every key.
@Observable
final class FadeHotKey {
    /// True between the press and the release of the shortcut.
    private(set) var isHeld = false
    /// True when another app took the shortcut first, so holding it does nothing here.
    private(set) var isTaken = false

    @ObservationIgnored private var hotKey: EventHotKeyRef?
    @ObservationIgnored private var handler: EventHandlerRef?
    private static let signature: OSType = 0x4D_4C_46_44  // "MLFD"

    /// Listens for the store's shortcut from now on, and again each time the user records another one.
    func start(_ garland: GarlandStore) {
        installHandler()
        Task { [weak self] in
            for await shortcut in Observations({ garland.fadeShortcut }) {
                guard let self else { return }
                register(shortcut)
            }
        }
    }

    /// The handler holds this object without retaining it, so both go before it does.
    isolated deinit {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let handler { RemoveEventHandler(handler) }
    }

    private func installHandler() {
        guard handler == nil else { return }
        let events = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased)),
        ]
        // Carbon calls a C function, so `self` travels as a raw pointer. `deinit` removes the handler.
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, context in
                guard let event, let context else { return OSStatus(eventNotHandledErr) }
                let isPressed = GetEventKind(event) == UInt32(kEventHotKeyPressed)
                MainActor.assumeIsolated {
                    Unmanaged<FadeHotKey>.fromOpaque(context).takeUnretainedValue().isHeld = isPressed
                }
                return noErr
            }, events.count, events, Unmanaged.passUnretained(self).toOpaque(), &handler)
    }

    private func register(_ shortcut: Shortcut) {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        hotKey = nil
        isHeld = false
        let id = EventHotKeyID(signature: Self.signature, id: 1)
        let status = RegisterEventHotKey(
            UInt32(shortcut.keyCode), Self.carbonModifiers(shortcut.modifiers), id, GetApplicationEventTarget(), 0,
            &hotKey)
        isTaken = status != noErr
    }

    private static func carbonModifiers(_ modifiers: Shortcut.Modifiers) -> UInt32 {
        let bits: [(Shortcut.Modifiers, Int)] = [
            (.control, controlKey), (.option, optionKey), (.shift, shiftKey), (.command, cmdKey),
        ]
        return bits.reduce(0) { modifiers.contains($1.0) ? $0 | UInt32($1.1) : $0 }
    }
}
