import SwiftUI
import CoreLocation

struct SettingsView: View {
    @EnvironmentObject private var location: LocationService
    @EnvironmentObject private var store: SubscriptionStore
    @EnvironmentObject private var auth: DiscordAuthService

    var body: some View {
        NavigationStack {
            List {
                Section("Discord account") {
                    if let profile = auth.profile {
                        LabeledContent("Signed in as", value: profile.displayName)
                        LabeledContent("Discord ID", value: profile.id)
                    }
                    Button("Sign out of Discord", role: .destructive) {
                        Task { await auth.signOut() }
                    }
                }
                Section("Location") {
                    LabeledContent("Permission", value: permissionText)
                    LabeledContent("Simulation", value: "In-app preview only")
                    Button("Request location permission") { location.requestPermission() }
                }
                Section("Compatibility") {
                    Text("Juno cannot change the location reported by iOS to other apps. Public third-party apps cannot override system-wide Core Location. Xcode's simulated locations are developer/test tooling for a running debug session, not a capability that an App Store app can activate.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Juno PRO") {
                    LabeledContent("Status", value: store.isPro ? "Active" : "Free")
                    Button("Subscribe — €4.99/month") { Task { await store.purchasePro() } }
                    Button("Restore purchases") { Task { await store.restore() } }
                    if let message = store.message { Text(message).font(.caption).foregroundStyle(.secondary) }
                    Text("Configure the product identifier in App Store Connect before release.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section("About") {
                    LabeledContent("Version", value: "0.1.0")
                    Text("Juno GPS stores saved places and routes locally on this device. Location updates are requested only while the app is in use.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
        }
    }

    private var permissionText: String {
        switch location.authorization {
        case .authorizedAlways: "Always"
        case .authorizedWhenInUse: "While Using"
        case .denied: "Denied"
        case .restricted: "Restricted"
        case .notDetermined: "Not requested"
        @unknown default: "Unknown"
        }
    }
}
