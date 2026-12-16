import SwiftUI

/// Starts the app with the Mac.
struct LoginToggle: View {
    @State private var opensAtLogin = LoginItem.isEnabled
    @State private var problem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Toggle("Open at login", isOn: $opensAtLogin)
                .toggleStyle(.checkbox)
                .onChange(of: opensAtLogin) { _, isEnabled in change(to: isEnabled) }
            if let problem { Text(problem).font(TextRole.caption).foregroundStyle(.red) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func change(to isEnabled: Bool) {
        guard isEnabled != LoginItem.isEnabled else { return }
        do {
            try LoginItem.setEnabled(isEnabled)
            problem = nil
        } catch {
            problem = "macOS refused the change. \(error.localizedDescription)"
            opensAtLogin = LoginItem.isEnabled
        }
    }
}
