import CoreAudio
import Darwin
import MerryCore

/// Asks Core Audio which processes play sound or use a microphone. It hears none of it, so it needs no permission.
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
            })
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
    init(_ selector: AudioObjectPropertySelector) {
        self.init(
            mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    }
}

nonisolated extension AudioObjectID {
    /// Nil when the process has ended meanwhile.
    fileprivate func number(_ selector: AudioObjectPropertySelector) -> UInt32? {
        var address = AudioObjectPropertyAddress(selector)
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
