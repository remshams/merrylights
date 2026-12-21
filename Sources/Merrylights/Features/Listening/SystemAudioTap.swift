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

    func start(onTones: @escaping @MainActor (Set<Int>, Double) -> Void, onFailure: @escaping @MainActor () -> Void) {
        session += 1
        let current = session
        let report: Report = { [weak self] tones, time in
            Task { @MainActor in if self?.session == current { onTones(tones, time) } }
        }
        perform { [weak self] tap in
            guard !tap.open(report) else { return }
            Task { @MainActor in if self?.session == current { onFailure() } }
        }
    }

    func stop() {
        session += 1
        perform { $0.close() }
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
    /// Nil while the tap is closed.
    private var report: Report?
    private static let system = AudioObjectID(kAudioObjectSystemObject)
    private static let output = address(of: kAudioHardwarePropertyDefaultOutputDevice)

    /// Returns false when Core Audio refuses. Opens the tap again when the user changes the output device, because the
    /// sample rate can change with it.
    func open(_ report: @escaping Report) -> Bool {
        guard connect(report) else { return false }
        self.report = report
        let listener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { await self?.reconnect() }
        }
        var output = Self.output
        AudioObjectAddPropertyListenerBlock(Self.system, &output, queue, listener)
        outputListener = listener
        return true
    }

    func close() {
        if let outputListener {
            var output = Self.output
            AudioObjectRemovePropertyListenerBlock(Self.system, &output, queue, outputListener)
        }
        outputListener = nil
        report = nil
        disconnect()
    }

    private func reconnect() {
        // The change may arrive after the tap was closed.
        guard let report else { return }
        disconnect()
        // Without an output device this can fail. The next change of the device tries again.
        _ = connect(report)
    }

    private func connect(_ report: @escaping Report) -> Bool {
        let description = CATapDescription(monoGlobalTapButExcludeProcesses: [])
        description.isPrivate = true
        let settings: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Merrylights",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: description.uuid.uuidString]],
        ]
        guard AudioHardwareCreateProcessTap(description, &tap) == noErr, let rate = sampleRate,
            AudioHardwareCreateAggregateDevice(settings as CFDictionary, &device) == noErr,
            AudioDeviceCreateIOProcIDWithBlock(
                &callback, device, DispatchQueue(label: "Merrylights tones", qos: .userInteractive),
                Self.listener(ToneDetector(sampleRate: rate), report)) == noErr,
            AudioDeviceStart(device, callback) == noErr
        else {
            disconnect()
            return false
        }
        return true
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
        var address = Self.address(of: kAudioTapPropertyFormat)
        var format = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        guard AudioObjectGetPropertyData(tap, &address, 0, nil, &size, &format) == noErr, format.mSampleRate > 0
        else { return nil }
        return format.mSampleRate
    }

    private static func address(of selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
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
