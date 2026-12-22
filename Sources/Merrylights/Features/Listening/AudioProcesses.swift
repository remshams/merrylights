import CoreAudio
import Darwin
import MerryCore

/// Asks Core Audio which processes play sound or use a microphone, and whether the Mac is muted. It hears none of it, so
/// it needs no permission.
nonisolated enum AudioProcesses {
    /// Siri may wait for its name all day. That is no call.
    private static let siri = "com.apple.CoreSpeech"

    /// A process that ends meanwhile counts as silent.
    static var otherApps: OtherApps {
        // The music box plays in this process, and the tap counts as a microphone.
        let others = ((try? AudioHardwareSystem.shared.processes) ?? []).filter { (try? $0.pid) != getpid() }
        return OtherApps(
            arePlaying: others.contains { (try? $0.isRunningOutput) == true },
            useMicrophone: others.contains { (try? $0.isRunningInput) == true && (try? $0.bundleID) != siri },
            isMacMuted: isMacMuted)
    }

    /// macOS also mutes an output whose volume is zero. An output without a mute switch, such as many displays, never
    /// counts as muted.
    private static var isMacMuted: Bool {
        let mute = PropertyAddress(kAudioDevicePropertyMute, scope: kAudioDevicePropertyScopeOutput)
        return (try? AudioHardwareSystem.shared.defaultOutputDevice?.propertyData(address: mute))?.first == 1
    }
}
