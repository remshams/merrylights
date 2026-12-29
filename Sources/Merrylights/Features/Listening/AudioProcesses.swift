import CoreAudio
import Darwin
import MerryCore

/// Asks Core Audio which processes play sound or use a microphone, and whether the Mac is muted. It hears none of it, so
/// it needs no permission.
nonisolated enum AudioProcesses {
    /// Siri may wait for its name all day. That is no call.
    private static let siri = "com.apple.CoreSpeech"

    /// False only when every output of the Mac rests, so nothing plays. Core Audio answers this much faster than what each
    /// process does. An output runs for any app, also when it isn't the default one, and may go on for a while in silence.
    static var mayPlay: Bool {
        // An output that can't answer may run.
        guard let devices = try? AudioHardwareSystem.shared.devices else { return true }
        return devices.contains {
            (try? $0.isRunningInAProcess) != false && (try? $0.outputStreamConfiguration)?.isEmpty != true
        }
    }

    /// A process that ends meanwhile counts as silent.
    static var otherApps: OtherApps {
        // The music box plays in this process, and the tap counts as a microphone.
        let others = ((try? AudioHardwareSystem.shared.processes) ?? []).filter { (try? $0.pid) != getpid() }
        return OtherApps(
            arePlaying: others.contains { (try? $0.isRunningOutput) == true },
            useMicrophone: others.contains { usesMicrophone($0) && (try? $0.bundleID) != siri },
            isMacMuted: isMacMuted)
    }

    /// Core Audio names the real devices, also when the process records through a private aggregate device.
    private static func usesMicrophone(_ process: AudioHardwareProcess) -> Bool {
        let devices = PropertyAddress(kAudioProcessPropertyDevices, scope: kAudioObjectPropertyScopeInput)
        return OtherApps.usesMicrophone(
            isRecording: (try? process.isRunningInput) == true,
            inputDevices: try? process.propertyDataSize(address: devices) / MemoryLayout<AudioObjectID>.size)
    }

    /// macOS also mutes an output whose volume is zero. An output without a mute switch, such as many displays, never
    /// counts as muted.
    private static var isMacMuted: Bool {
        let mute = PropertyAddress(kAudioDevicePropertyMute, scope: kAudioDevicePropertyScopeOutput)
        return (try? AudioHardwareSystem.shared.defaultOutputDevice?.propertyData(address: mute))?.first == 1
    }
}
