import SwiftUI

struct RootView: View {
    @EnvironmentObject private var auth: DiscordAuthService

    var body: some View {
        Group {
            if !auth.hasCheckedSession {
                ProgressView("Checking Discord session…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.black)
            } else if auth.isAuthenticated {
                TabView {
                    MapHomeView().tabItem { Label("Map", systemImage: "map.fill") }
                    PlacesView().tabItem { Label("Places", systemImage: "bookmark.fill") }
                    RoutesView().tabItem { Label("Routes", systemImage: "point.topleft.down.to.point.bottomright.curvepath") }
                    AssistantView().tabItem { Label("Juno AI", systemImage: "sparkles") }
                    SettingsView().tabItem { Label("Settings", systemImage: "gearshape.fill") }
                }
                .tint(.white)
            } else {
                DiscordLoginView()
            }
        }
        .task { await auth.restoreSession() }
    }
}
