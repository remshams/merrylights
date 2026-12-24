import Carbon.HIToolbox

/// Keys that reach the app from any other app, which then doesn't get them. A Carbon hot key reports the press and the
/// release, with their times, and needs no privacy permission, unlike watching every key.
final class HotKey {
    /// Tells the hot keys of the app apart.
    enum Purpose: UInt32 { case fade = 1, stopSurprise }

    /// "MLFD", the same for every hot key of the app.
    private static let signature: OSType = 0x4D_4C_46_44

    private let purpose: Purpose
    /// Both get the seconds since the Mac started, which only move forward.
    private let onPress: (Double) -> Void
    private let onRelease: (Double) -> Void
    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?

    init(_ purpose: Purpose, onPress: @escaping (Double) -> Void, onRelease: @escaping (Double) -> Void = { _ in }) {
        self.purpose = purpose
        self.onPress = onPress
        self.onRelease = onRelease
        installHandler()
    }

    /// The handler holds this object without retaining it, so both go before it does.
    isolated deinit {
        unregister()
        if let handler { RemoveEventHandler(handler) }
    }

    /// Listens for these keys and no others from now on. `modifiers` are Carbon's bits. False when another app took them
    /// first.
    func register(keyCode: Int, modifiers: Int = 0) -> Bool {
        unregister()
        let status = RegisterEventHotKey(
            UInt32(keyCode), UInt32(modifiers), EventHotKeyID(signature: Self.signature, id: purpose.rawValue),
            GetApplicationEventTarget(), 0, &hotKey)
        return status == noErr
    }

    /// Gives the keys back to the other apps.
    func unregister() {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        hotKey = nil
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
                        MemoryLayout<EventHotKeyID>.size, nil, &id) == noErr
                else { return OSStatus(eventNotHandledErr) }
                let isPressed = GetEventKind(event) == UInt32(kEventHotKeyPressed)
                let time = GetEventTime(event)
                return MainActor.assumeIsolated {
                    let hotKey = Unmanaged<HotKey>.fromOpaque(context).takeUnretainedValue()
                    // Every hot key has a handler, and Carbon asks the next one.
                    guard id.signature == HotKey.signature, id.id == hotKey.purpose.rawValue else {
                        return OSStatus(eventNotHandledErr)
                    }
                    if isPressed { hotKey.onPress(time) } else { hotKey.onRelease(time) }
                    return noErr
                }
            }, events.count, events, Unmanaged.passUnretained(self).toOpaque(), &handler)
    }
}
