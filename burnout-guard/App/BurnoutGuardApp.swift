import SwiftUI

@main
struct BurnoutGuardApp: App {
    @State private var model = AppModel()
    @State private var subscriptions = SubscriptionManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(subscriptions)
                .tint(Theme.accent)
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if !model.hasOnboarded {
                OnboardingView()
            } else if subscriptions.isLoading {
                ProgressView()
            } else if subscriptions.hasAccess {
                MainTabView()
            } else {
                PaywallView()
            }
        }
        .animation(.default, value: model.hasOnboarded)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                model.refreshForNewDay()
                Task { await subscriptions.refreshEntitlement() }
            }
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Today", systemImage: "sun.max") }
            TrendsView()
                .tabItem { Label("Trends", systemImage: "chart.xyaxis.line") }
            LibraryView()
                .tabItem { Label("Library", systemImage: "book") }
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
    }
}
