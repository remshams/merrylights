import SwiftUI

/// Rows for a section of a grouped form that are built only once they come near the visible part of the page.
///
/// A grouped form builds all of its rows at once, however many there are. To the form, these are a single row, so they
/// draw the lines between them and keep the distances of a form's own rows themselves.
///
/// Tab can't get to a row that isn't built. With `buildsAll`, they are plain rows of the form.
struct LazyFormRows<Item: Identifiable & Equatable, Row: View>: View {
    let items: [Item]
    let buildsAll: Bool
    @ViewBuilder let row: (Item) -> Row

    /// The room a grouped form leaves above and below what is in a row.
    private let inset: CGFloat = 10
    private let lineHeight: CGFloat = 1

    var body: some View {
        if buildsAll { ForEach(items) { row($0) } } else { lazyRows }
    }

    private var lazyRows: some View {
        LazyVStack(spacing: 0) {
            ForEach(items) { item in
                VStack(spacing: 0) {
                    // The first row has no line but keeps its room. SwiftUI guesses the height of the rows it hasn't
                    // built from the others, and with one odd row the page would jump when a song comes or goes.
                    Divider().frame(height: lineHeight).opacity(item == items.first ? 0 : 1)
                    row(item).padding(.vertical, inset)
                }
            }
        }
        // The form already leaves this room around all of them.
        .padding(.top, -inset - lineHeight).padding(.bottom, -inset)
    }
}
