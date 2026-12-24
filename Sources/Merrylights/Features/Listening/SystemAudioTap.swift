import CoreAudio
import Foundation
import MerryCore
import Security

/// Takes the tones that start and the system uptime.
private typealias Report = @Sendable (Set<Int>, Double) -> Void

/// Listens to what all apps play through a Core Audio tap. It keeps no sound, only the tones that start.
final class SystemAudioTap: SystemAudio {
    private let tap = AudioTap()
    /// Goes up with each start and stop, so what an older start reports is ignored.
    private var session = 0

    /// The requirement that macOS checks the app against. It names the certificate, or this very build when the app has
    /// none.
    let permissionHolder: String = {
        var code: SecCode?
        var file: SecStaticCode?
        var requirement: SecRequirement?
        var text: CFString?
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code,
            SecCodeCopyStaticCode(code, [], &file) == errSecSuccess, let file,
            SecCodeCopyDesignatedRequirement(file, [], &requirement) == errSecSuccess, let requirement,
            SecRequirementCopyString(requirement, [], &text) == errSecSuccess, let text
        else { return "" }
        return text as String
    }()

    func start(
        onAnswer: @escaping @MainActor () -> Void, onTones: @escaping @MainActor (Set<Int>, Double) -> Void,
        onFailure: @escaping @MainActor () -> Void
    ) {
        session += 1
        let current = session
        let report: Report = { [weak self] tones, time in
            Task { @MainActor in if self?.session == current { onTones(tones, time) } }
        }
        let reportFailure: @Sendable () -> Void = { [weak self] in
            Task { @MainActor in if self?.session == current { onFailure() } }
        }
        perform {
            // Returns only when the question is answered.
            $0.open(report, reportFailure)
            Task { @MainActor in onAnswer() }
        }
    }

    func stop() {
        session += 1
        perform { $0.close() }
    }

    func checkOtherApps(report: @escaping @MainActor (OtherApps) -> Void) {
        // Core Audio may block this caller too while macOS asks for the permission.
        perform {
            let otherApps = $0.otherApps
            Task { @MainActor in report(otherApps) }
        }
    }

    /// Calls reach the tap in the order of `start` and `stop`, also while the question for the permission is open.
    private func perform(_ action: @escaping @Sendable (isolated AudioTap) -> Void) {
        tap.queue.async { [tap] in tap.assumeIsolated { action($0) } }
    }
}

/// The Core Audio objects behind the tap. They have a queue of their own, because Core Audio blocks its caller while
/// macOS asks the user for the permission.
private actor AudioTap {
    nonisolated let queue = DispatchSerialQueue(label: "Merrylights audio tap")
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    private var tap = AudioObjectID(kAudioObjectUnknown)
    private var device = AudioObjectID(kAudioObjectUnknown)
    private var callback: AudioDeviceIOProcID?
    private var outputListener: AudioObjectPropertyListenerBlock?
    /// What to call with the tones and after a failure. Nil while the tap is closed.
    private var listeners: (report: Report, reportFailure: @Sendable () -> Void)?
    private static let system = AudioObjectID(kAudioObjectSystemObject)
    private static let output = PropertyAddress(kAudioHardwarePropertyDefaultOutputDevice)

    /// Connects again when the user changes the output device, because the sample rate can change with it, and because
    /// Core Audio may refuse without an output device.
    func open(_ report: @escaping Report, _ reportFailure: @escaping @Sendable () -> Void) {
        listeners = (report, reportFailure)
        allowSleep(true)
        let listener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { await self?.reconnect() }
        }
        var output = Self.output
        AudioObjectAddPropertyListenerBlock(Self.system, &output, queue, listener)
        outputListener = listener
        connect()
    }

    /// While the tap is open, an app that uses a microphone must close it even when nothing plays. So only a closed tap
    /// may leave the processes alone.
    var otherApps: OtherApps {
        guard listeners != nil || AudioProcesses.mayPlay else {
            return OtherApps(arePlaying: false, useMicrophone: false, isMacMuted: false)
        }
        return AudioProcesses.otherApps
    }

    func close() {
        if let outputListener {
            var output = Self.output
            AudioObjectRemovePropertyListenerBlock(Self.system, &output, queue, outputListener)
        }
        outputListener = nil
        listeners = nil
        disconnect()
        allowSleep(false)
    }

    private func reconnect() {
        disconnect()
        connect()
    }

    private func connect() {
        // A device change may arrive after the tap was closed.
        guard let listeners else { return }
        let description = CATapDescription(monoGlobalTapButExcludeProcesses: [])
        description.isPrivate = true
        let settings: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Merrylights",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: description.uuid.uuidString]],
        ]
        guard AudioHardwareCreateProcessTap(description, &tap) == noErr, let rate = sampleRate,
            AudioHardwareCreateAggregateDevice(settings as CFDictionary, &device) == noErr,
            AudioDeviceCreateIOProcIDWithBlock(
                &callback, device, DispatchQueue(label: "Merrylights tones", qos: .userInteractive),
                Self.listener(ToneDetector(sampleRate: rate), listeners.report)) == noErr,
            AudioDeviceStart(device, callback) == noErr
        else {
            disconnect()
            return listeners.reportFailure()
        }
    }

    /// Core Audio keeps the Mac awake while sound flows, also into a tap, unless the app allows it to sleep.
    private func allowSleep(_ isAllowed: Bool) {
        var address = PropertyAddress(kAudioHardwarePropertySleepingIsAllowed)
        var value: UInt32 = isAllowed ? 1 : 0
        AudioObjectSetPropertyData(Self.system, &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &value)
    }

    private func disconnect() {
        if let callback {
            AudioDeviceStop(device, callback)
            AudioDeviceDestroyIOProcID(device, callback)
        }
        if device != kAudioObjectUnknown { AudioHardwareDestroyAggregateDevice(device) }
        if tap != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tap) }
        callback = nil
        device = AudioObjectID(kAudioObjectUnknown)
        tap = AudioObjectID(kAudioObjectUnknown)
    }

    private var sampleRate: Double? {
        var address = PropertyAddress(kAudioTapPropertyFormat)
        var format = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        guard AudioObjectGetPropertyData(tap, &address, 0, nil, &size, &format) == noErr, format.mSampleRate > 0
        else { return nil }
        return format.mSampleRate
    }

    private static func listener(
        _ detector: ToneDetector, _ report: @escaping Report
    ) -> AudioDeviceIOBlock {
        var detector = detector
        return { _, input, _, _, _ in
            guard let samples = input.pointee.mBuffers.mData else { return }
            let count = Int(input.pointee.mBuffers.mDataByteSize) / MemoryLayout<Float>.size
            let sound = UnsafeBufferPointer(start: samples.assumingMemoryBound(to: Float.self), count: count)
            let tones = detector.hear(sound)
            if !tones.isEmpty { report(tones, UptimeClock.now) }
        }
    }
}
