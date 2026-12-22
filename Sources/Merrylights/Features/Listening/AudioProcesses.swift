import CoreAudio
import Darwin
import MerryCore

/// Asks Core Audio which processes play sound or use a microphone, and whether the Mac is muted. It hears none of it, so it needs no permission.
nonisolated enum AudioProcesses {
    /// Siri may wait for its name all day. That is no call.
    private static let siri = "com.apple.CoreSpeech"

    static var otherApps: OtherApps {
        // The music box plays in this process, and the tap counts as a microphone.
        let others = processes.filter { $0.number(kAudioProcessPropertyPID) != UInt32(getpid()) }
        return OtherApps(
            arePlaying: others.contains { $0.number(kAudioProcessPropertyIsRunningOutput) == 1 },
            useMicrophone: others.contains {
                $0.number(kAudioProcessPropertyIsRunningInput) == 1 && $0.bundleIdentifier != siri
            }, areMuted: isMuted)
    }

    /// macOS also mutes an output whose volume is zero. An output without a mute switch, such as many displays, never
    /// counts as muted.
    private static var isMuted: Bool {
        AudioObjectID(kAudioObjectSystemObject).number(kAudioHardwarePropertyDefaultOutputDevice)?
            .number(kAudioDevicePropertyMute, scope: kAudioDevicePropertyScopeOutput) == 1
    }

    private static var processes: [AudioObjectID] {
        let system = AudioObjectID(kAudioObjectSystemObject)
        var address = AudioObjectPropertyAddress(kAudioHardwarePropertyProcessObjectList)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr else { return [] }
        var processes = [AudioObjectID](
            repeating: AudioObjectID(kAudioObjectUnknown), count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &processes) == noErr else { return [] }
        return processes
    }
}

nonisolated extension AudioObjectPropertyAddress {
    init(_ selector: AudioObjectPropertySelector, scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) {
        self.init(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }
}

nonisolated extension AudioObjectID {
    /// Nil when the object is gone or doesn't have this property.
    fileprivate func number(
        _ selector: AudioObjectPropertySelector, scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
    ) -> UInt32? {
        var address = AudioObjectPropertyAddress(selector, scope: scope)
        var number: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        return AudioObjectGetPropertyData(self, &address, 0, nil, &size, &number) == noErr ? number : nil
    }

    fileprivate var bundleIdentifier: String? {
        var address = AudioObjectPropertyAddress(kAudioProcessPropertyBundleID)
        var identifier: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(self, &address, 0, nil, &size, &identifier) == noErr else { return nil }
        return identifier?.takeRetainedValue() as String?
    }
}
