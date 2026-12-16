#!/usr/bin/env swift
// Prints what macOS reports about input, the lock and the night show, every few seconds and at every announcement.
// Run `swift scripts/watch-lock.swift | tee lock.txt`, lock the Mac, unlock it, and stop the script with Control-C.
// It reads numbers only, never keys or window contents, and needs no permission.
import AppKit

setvbuf(stdout, nil, _IOLBF, 0)

func idle(_ source: CGEventSourceStateID) -> String {
    let anyInput = CGEventType(rawValue: ~0)!
    return String(format: "%.1f", CGEventSource.secondsSinceLastEventType(source, eventType: anyInput))
}

func isNightShowUp() -> Bool {
    let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    return windows.contains {
        $0[kCGWindowOwnerName as String] as? String == "Merrylights"
            && $0[kCGWindowLayer as String] as? Int == Int(CGWindowLevelForKey(.screenSaverWindow))
    }
}

func report(_ event: String) {
    let session = CGSessionCopyCurrentDictionary() as? [String: Any]
    let isLocked = session?["CGSSessionScreenIsLocked"] as? Bool ?? false
    print(
        Date.now.formatted(Date.ISO8601FormatStyle(timeZone: .current).time(includingFractionalSeconds: true)), event,
        "combined=\(idle(.combinedSessionState))", "hid=\(idle(.hidSystemState))", "locked=\(isLocked)",
        "asleep=\(CGDisplayIsAsleep(CGMainDisplayID()) != 0)", "show=\(isNightShowUp())", separator: "  ")
}

final class Announcements: NSObject {
    @objc func arrived(_ notification: Notification) { report(notification.name.rawValue) }
}

let announcements = Announcements()
for name in ["com.apple.screenIsLocked", "com.apple.screenIsUnlocked"] {
    DistributedNotificationCenter.default().addObserver(
        announcements, selector: #selector(Announcements.arrived), name: Notification.Name(name), object: nil,
        suspensionBehavior: .deliverImmediately)
}
for name in [NSWorkspace.screensDidSleepNotification, NSWorkspace.screensDidWakeNotification] {
    NSWorkspace.shared.notificationCenter.addObserver(
        announcements, selector: #selector(Announcements.arrived), name: name, object: nil)
}
report("start")
Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in report("-") }
RunLoop.main.run()
