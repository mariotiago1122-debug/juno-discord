import SwiftUI
import SwiftData

@main
struct JunoGPSApp: App {
    @StateObject private var locationService = LocationService()
    @StateObject private var subscriptionStore = SubscriptionStore()
    @StateObject private var discordAuth = DiscordAuthService()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(locationService)
                .environmentObject(subscriptionStore)
                .environmentObject(discordAuth)
                .preferredColorScheme(.dark)
        }
        .modelContainer(for: [SavedPlace.self, RoutePlan.self])
    }
}
