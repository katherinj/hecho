import SwiftUI
import MapKit

struct MemoryMapView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(Router.self) private var router
    @State private var model: MemoryMapViewModel?
    @State private var position: MapCameraPosition = .automatic

    var body: some View {
        ZStack(alignment: .top) {
            if let model {
                Map(position: $position, selection: Binding(
                    get: { model.selected?.id },
                    set: { id in withAnimation(Theme.Motion.gentle) { model.selected = model.visible.first { $0.id == id } } })) {
                    ForEach(model.visible) { s in
                        Annotation(s.memory.title, coordinate: CLLocationCoordinate2D(latitude: s.memory.latitude!, longitude: s.memory.longitude!)) {
                            MapPin(category: s.memory.category)
                                .scaleEffect(model.selected?.id == s.id ? 1.3 : 1)
                                .animation(Theme.Motion.snappy, value: model.selected?.id)
                        }
                        .tag(s.id)
                    }
                }
                .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
                .mapControls { MapCompass(); MapScaleView() }

                VStack(spacing: Theme.Spacing.sm) {
                    filters(model)
                    if !model.isLoading && model.visible.isEmpty {
                        Text(model.memories.isEmpty
                             ? "Memories with a location will appear here as pins."
                             : "No memories match these filters.")
                            .font(.footnote)
                            .padding(.horizontal, 14).padding(.vertical, 10)
                            .background(Capsule().fill(Theme.Colors.surface).shadow(color: Theme.Colors.shadow, radius: 6))
                    }
                }
                .padding(.top, Theme.Spacing.xs)

                if let selected = model.selected {
                    VStack {
                        Spacer()
                        Button { router.push(.memory(selected.id)) } label: { preview(selected) }
                            .buttonStyle(.card)
                            .padding(.horizontal, Theme.Spacing.screen)
                            .padding(.bottom, ScrapbookTabBar.clearance + Theme.Spacing.sm)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
        }
        .statusBarScrim()
        .toolbar(.hidden, for: .navigationBar)
        .task(id: env.changes.version) {
            if model == nil { model = MemoryMapViewModel(env: env) }
            await model?.load()
            position = .automatic
        }
        .onChange(of: model?.scope) { Task { await model?.load(); position = .automatic } }
        .onChange(of: model?.category) { position = .automatic }
        .onChange(of: model?.year) { position = .automatic }
    }

    private func filters(_ model: MemoryMapViewModel) -> some View {
        @Bindable var model = model
        return VStack(spacing: Theme.Spacing.xs) {
            Picker("Map", selection: $model.scope) {
                ForEach(MemoryMapViewModel.Scope.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 260)

            HStack(spacing: 8) {
                Menu {
                    Button("All categories") { model.category = nil }
                    ForEach(ExperienceCategory.allCases) { c in
                        Button { model.category = c } label: { Label(c.title, systemImage: c.symbol) }
                    }
                } label: {
                    Label(model.category?.title ?? "Category", systemImage: "line.3.horizontal.decrease")
                }
                .buttonStyle(PillButtonStyle(isSelected: model.category != nil))

                Menu {
                    Button("Any year") { model.year = nil }
                    ForEach(model.years, id: \.self) { y in Button(String(y)) { model.year = y } }
                } label: {
                    Label(model.year.map(String.init) ?? "Year", systemImage: "calendar")
                }
                .buttonStyle(PillButtonStyle(isSelected: model.year != nil))
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
            .fill(Theme.Colors.background.opacity(0.94)).shadow(color: Theme.Colors.shadow, radius: 10, y: 4))
    }

    private func preview(_ s: MemorySummary) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            StoredImage(url: s.cover?.mediaURL, category: s.memory.category, seed: s.cover?.id ?? s.id)
                .frame(width: 72, height: 72)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm))
            VStack(alignment: .leading, spacing: 4) {
                Text(s.memory.title).font(.system(.headline, design: .serif)).lineLimit(2)
                    .multilineTextAlignment(.leading)
                TagLabel(text: s.memory.locationName, symbol: "mappin")
                Text(s.memory.completionDate.shortDate).font(.caption).foregroundStyle(Theme.Colors.inkTertiary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(Theme.Colors.inkTertiary)
        }
        .scrapCard(padding: Theme.Spacing.sm)
    }
}
