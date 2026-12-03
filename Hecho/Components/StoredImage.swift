import SwiftUI

/// Shows a stored photo (local or remote) and falls back to illustrated artwork.
/// Fills its frame; size it from outside.
struct StoredImage: View {
    var url: URL?
    var category: ExperienceCategory
    var seed: UUID
    var showsSymbol = true

    @State private var image: UIImage?
    @State private var failed = false

    var body: some View {
        Color.clear
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                } else {
                    ArtworkView(category: category, seed: seed, showsSymbol: showsSymbol)
                        .overlay {
                            if url != nil && !failed {
                                ProgressView().tint(Theme.Palette.paperWhite)
                            }
                        }
                }
            }
            .clipped()
            .task(id: url) {
                guard let url else { image = nil; return }
                let loaded = await ImageLoader.shared.image(for: url)
                withAnimation(.easeOut(duration: 0.25)) {
                    image = loaded
                    failed = loaded == nil
                }
            }
    }
}
