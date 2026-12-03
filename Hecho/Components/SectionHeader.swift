import SwiftUI

/// Editorial section header: small eyebrow above a serif title, optional trailing action.
struct SectionHeader: View {
    var eyebrow: String?
    var title: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        HStack(alignment: .lastTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                if let eyebrow { Text(eyebrow).eyebrowStyle() }
                Text(title)
                    .font(.hTitle2)
                    .foregroundStyle(Theme.Colors.ink)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Spacer()
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.Colors.accent)
            }
        }
        .padding(.horizontal, Theme.Spacing.screen)
    }
}
