import SwiftUI

/// A card in a grid of choices.
struct ChoiceCard<Picture: View>: View {
    let title: String
    let detail: String
    let isSelected: Bool
    let action: () -> Void
    @ViewBuilder let picture: Picture

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.medium) {
                picture
                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    Text(title).font(TextRole.heading)
                    Text(detail).font(TextRole.caption).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(Spacing.medium)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .fill(
                        isSelected
                            ? Paint.cranberry.opacity(Emphasis.selectedFill) : .primary.opacity(Emphasis.restingFill))
            )
            .overlay {
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .strokeBorder(isSelected ? Paint.cranberry : .clear, lineWidth: 2)
            }
            .contentShape(.rect(cornerRadius: CornerRadius.medium))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
