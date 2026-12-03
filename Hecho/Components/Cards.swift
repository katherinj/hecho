import SwiftUI

/// Postcard-style card for an upcoming or saved experience.
struct ExperiencePostcard: View {
    var experience: Experience
    var width: CGFloat = 220

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StoredImage(url: experience.coverImageURL, category: experience.category, seed: experience.id)
                .frame(height: width * 0.62)
                .overlay(alignment: .topLeading) {
                    if let date = experience.targetDate {
                        Text(date.relativeDayLabel)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .background(Capsule().fill(Theme.Palette.paperWhite.opacity(0.92)))
                            .foregroundStyle(Theme.Colors.ink)
                            .padding(10)
                    }
                }
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: Theme.Radius.lg, topTrailingRadius: Theme.Radius.lg, style: .continuous))
            VStack(alignment: .leading, spacing: 6) {
                Text(experience.title)
                    .font(.system(.headline, design: .serif))
                    .foregroundStyle(Theme.Colors.ink)
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
                HStack {
                    if !experience.locationName.isEmpty {
                        TagLabel(text: experience.locationName, symbol: "mappin")
                    } else {
                        TagLabel(text: experience.category.title, symbol: experience.category.symbol)
                    }
                    Spacer(minLength: 0)
                    if let date = experience.targetDate {
                        Text(date.formatted(.dateTime.month(.abbreviated).day()))
                            .font(.handwritten(15, relativeTo: .caption))
                            .foregroundStyle(Theme.Colors.accent)
                    }
                }
            }
            .padding(Theme.Spacing.sm)
        }
        .frame(width: width)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .fill(Theme.Colors.surface)
                .shadow(color: Theme.Colors.shadow, radius: 10, x: 0, y: 4)
        )
        .accessibilityElement(children: .combine)
    }
}

/// Card summarising a bucket list with cover, progress and collaborators.
struct ListCard: View {
    var summary: ListSummary
    var width: CGFloat? = 260
    var coverHeight: CGFloat = 130

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StoredImage(url: summary.list.coverImageURL, category: summary.list.category, seed: summary.coverSeed)
                .frame(height: coverHeight)
                .overlay(alignment: .topTrailing) {
                    Image(systemName: summary.list.visibility.symbol)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.Colors.ink)
                        .frame(width: 26, height: 26)
                        .background(Circle().fill(Theme.Palette.paperWhite.opacity(0.9)))
                        .padding(10)
                        .accessibilityLabel("Visible to \(summary.list.visibility.title)")
                }
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: Theme.Radius.lg, topTrailingRadius: Theme.Radius.lg, style: .continuous))
            VStack(alignment: .leading, spacing: 10) {
                Text(summary.list.title)
                    .font(.system(.headline, design: .serif))
                    .foregroundStyle(Theme.Colors.ink)
                    .lineLimit(1)
                StitchedProgressBar(value: summary.progress, tint: summary.list.category.tint.mix(with: Theme.Palette.darkBrown, by: 0.1))
                HStack {
                    Text("\(summary.completed) of \(summary.total) done")
                        .font(.caption)
                        .foregroundStyle(Theme.Colors.inkSecondary)
                    Spacer()
                    if !summary.collaborators.isEmpty {
                        AvatarStack(users: summary.members, size: 22)
                    }
                }
            }
            .padding(Theme.Spacing.sm)
        }
        .frame(width: width)
        .frame(maxWidth: width == nil ? .infinity : nil)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .fill(Theme.Colors.surface)
                .shadow(color: Theme.Colors.shadow, radius: 10, x: 0, y: 4)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(summary.list.title), \(summary.completed) of \(summary.total) done")
    }
}

/// A memory rendered as a small Polaroid.
struct MemoryPolaroid: View {
    var summary: MemorySummary
    var tiltRange: Double = 3

    var body: some View {
        Polaroid(caption: summary.cover?.caption.isEmpty == false ? summary.cover?.caption : summary.memory.title,
                 tilt: summary.memory.id.tilt(tiltRange)) {
            StoredImage(url: summary.cover?.mediaURL, category: summary.memory.category,
                        seed: summary.cover?.id ?? summary.memory.id)
        }
        .accessibilityLabel("Memory: \(summary.memory.title), \(summary.memory.completionDate.shortDate)")
    }
}

/// Row for an activity feed item.
struct ActivityRow: View {
    var item: ActivityItem
    var actor: User?

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.sm) {
            AvatarView(user: actor, size: 36)
            VStack(alignment: .leading, spacing: 3) {
                (Text(actor?.firstName ?? "Someone").fontWeight(.semibold) + Text(" ") + Text(item.summary))
                    .font(.subheadline)
                    .foregroundStyle(Theme.Colors.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(item.createdAt.formatted(.relative(presentation: .named)))
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.inkTertiary)
            }
            Spacer(minLength: 0)
            Image(systemName: icon)
                .font(.footnote)
                .foregroundStyle(Theme.Colors.accent)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }

    private var icon: String {
        switch item.kind {
        case .completedExperience: "checkmark.seal"
        case .addedExperience: "plus.circle"
        case .createdMemory: "photo.on.rectangle"
        case .commented: "bubble.left"
        case .joinedList: "person.badge.plus"
        case .reacted: "heart"
        }
    }
}
