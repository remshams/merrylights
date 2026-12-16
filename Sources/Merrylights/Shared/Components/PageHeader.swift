import SwiftUI

/// The title of a page in the main window and one line about it.
struct PageHeader: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Text(title).font(TextRole.title).accessibilityAddTraits(.isHeader)
            Text(detail).font(TextRole.detail).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
