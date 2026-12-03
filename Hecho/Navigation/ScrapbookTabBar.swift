import SwiftUI

/// Custom bottom bar: a floating paper strip with a terracotta marker under the active tab.
struct ScrapbookTabBar: View {
    /// Space screens should leave at the bottom so content and floating buttons clear the bar.
    static let clearance: CGFloat = 92

    @Bindable var router: Router
    @Namespace private var marker

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                let selected = router.selectedTab == tab
                Button {
                    withAnimation(Theme.Motion.snappy) { router.select(tab) }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: selected ? tab.symbol + ".fill" : tab.symbol)
                            .font(.system(size: 19, weight: selected ? .semibold : .regular))
                            .symbolRenderingMode(.monochrome)
                            .frame(height: 24)
                        Text(tab.title)
                            .font(.system(size: 10, weight: selected ? .semibold : .medium))
                        ZStack {
                            if selected {
                                Capsule()
                                    .fill(Theme.Colors.accent)
                                    .matchedGeometryEffect(id: "marker", in: marker)
                            }
                        }
                        .frame(width: 18, height: 3)
                    }
                    .foregroundStyle(selected ? Theme.Colors.ink : Theme.Colors.inkTertiary)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
                .accessibilityAddTraits(selected ? [.isSelected, .isButton] : .isButton)
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 6)
        .padding(.horizontal, 6)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous)
                .fill(Theme.Colors.surface)
                .shadow(color: Theme.Colors.shadow, radius: 16, x: 0, y: 6)
        )
        .padding(.horizontal, 14)
        .sensoryFeedback(.selection, trigger: router.selectedTab)
    }
}
