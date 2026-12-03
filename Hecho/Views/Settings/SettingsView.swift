import SwiftUI
import UserNotifications

struct SettingsView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined
    @State private var confirmReset = false
    @State private var error: String?

    var body: some View {
        @Bindable var entitlements = env.entitlements
        Form {
            if let user = env.session.currentUser {
                Section {
                    Toggle("Private profile", isOn: binding(user, \.isPrivateProfile))
                    Toggle("Show memory locations on my profile", isOn: binding(user, \.shareMemoryLocations))
                } header: { Text("Privacy") } footer: {
                    Text("Private profiles are only visible to followers. Memory locations are hidden from others unless you turn them on — your own map always shows them to you.")
                }
            }

            Section {
                HStack {
                    Label("Reminders", systemImage: "bell")
                    Spacer()
                    Text(statusText).foregroundStyle(Theme.Colors.inkSecondary)
                }
                if notificationStatus == .notDetermined {
                    Button("Allow reminders") {
                        Task {
                            _ = await env.notifications.requestAuthorization()
                            notificationStatus = await env.notifications.authorizationStatus()
                        }
                    }
                } else if notificationStatus == .denied {
                    Button("Open iOS Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }
                }
            } header: { Text("Notifications") } footer: {
                Text("Hecho only sends reminders you set for planned experiences.")
            }

            Section {
                Toggle("Preview Premium features", isOn: $entitlements.previewPremium)
                ForEach(PremiumFeature.allCases) { f in
                    Label(f.title, systemImage: env.entitlements.isUnlocked(f) ? "checkmark.circle.fill" : "lock")
                        .foregroundStyle(env.entitlements.isUnlocked(f) ? Theme.Colors.ink : Theme.Colors.inkTertiary)
                }
            } header: { Text("Hecho Premium") } footer: {
                Text("Subscriptions aren't available yet. This developer toggle lets you try Premium features before StoreKit is connected.")
            }

            Section {
                LabeledContent("Data", value: "On this device")
                LabeledContent("AI helper", value: "Offline demo")
                LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "–")
            } header: { Text("About") } footer: {
                Text("Your scrapbook is stored locally. Sharing and collaboration with real people will turn on when Hecho accounts launch.")
            }

            Section {
                Button("Erase everything and start over", role: .destructive) { confirmReset = true }
            }
        }
        .scrollContentBackground(.hidden)
        .paperBackground()
        .navigationTitle("Settings")
        .task { notificationStatus = await env.notifications.authorizationStatus() }
        .confirmationDialog("Erase everything?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Erase all data", role: .destructive) {
                do { try env.resetEverything() } catch { self.error = error.localizedDescription }
            }
        } message: {
            Text("This permanently deletes every list, experience, memory and photo on this device. It can't be undone.")
        }
        .alert("Something went wrong", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(error ?? "") }
    }

    private var statusText: String {
        switch notificationStatus {
        case .authorized, .provisional, .ephemeral: "On"
        case .denied: "Off"
        default: "Not set"
        }
    }

    private func binding(_ user: User, _ keyPath: WritableKeyPath<User, Bool>) -> Binding<Bool> {
        Binding(
            get: { env.session.currentUser?[keyPath: keyPath] ?? false },
            set: { newValue in
                var updated = env.session.currentUser ?? user
                updated[keyPath: keyPath] = newValue
                Task { try? await env.session.update(updated) }
            })
    }
}
