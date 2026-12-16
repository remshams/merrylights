import ServiceManagement

/// The "open at login" entry in System Settings.
enum LoginItem {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    static func setEnabled(_ isEnabled: Bool) throws {
        if isEnabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
    }
}
