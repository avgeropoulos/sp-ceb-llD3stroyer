import SwiftUI
import UserNotifications

extension Notification.Name {
    static let openTrends = Notification.Name("BurnoutGuardOpenTrends")
}

/// Opens Trends when the weekly recap notification is tapped.
final class NotificationRouter: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let open = response.notification.request.content.userInfo["open"] as? String
        if open == "trends" {
            await MainActor.run { NotificationCenter.default.post(name: .openTrends, object: nil) }
        } else if open == "threeGoodThings" {
            // Nurse app: the Three good things reminder opens the entry screen.
            await MainActor.run {
                PendingNotificationOpen.threeGoodThings = true
                NotificationCenter.default.post(name: .openThreeGoodThings, object: nil)
            }
        }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}

@main
struct BurnoutGuardApp: App {
    private let notificationRouter = NotificationRouter()
    @State private var model: AppModel
    @State private var subscriptions: SubscriptionManager
    @State private var content: ContentUpdater

    init() {
        // The edition decides which content is built in, so it must be set before anything else.
        AppInfo.configureEdition()
        _model = State(initialValue: AppModel())
        _subscriptions = State(initialValue: SubscriptionManager())
        _content = State(initialValue: ContentUpdater())
        UNUserNotificationCenter.current().delegate = notificationRouter
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(subscriptions)
                .environment(content)
                .tint(Theme.accent)
                .fontDesign(Theme.fontDesign)
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(ContentUpdater.self) private var content
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if !model.hasOnboarded {
                OnboardingView()
            } else if subscriptions.isLoading {
                ProgressView()
            } else if subscriptions.hasAccess {
                if AppInfo.isNurse {
                    // Nurse app only: five tabs with their own colours (docs/NURSE-NAV.md).
                    NurseMainTabView()
                } else {
                    MainTabView()
                }
            } else if model.freeLook {
                // Nurse app only: after the free first check-in, the tabs for the rest of this app session, until
                // the user leaves Today (docs/SHIFTBLOOM-FIRST-WEEK.md E.20).
                NurseMainTabView(firstSession: true)
            } else if model.showsSnapshot(hasAccess: subscriptions.hasAccess) {
                // Nurse app only: the free burnout snapshot, before the first check-in.
                BurnoutSnapshotFlow()
            } else if model.snapshotStage == .plan {
                // Nurse app only: "Start my 12-week plan" on the snapshot.
                PaywallView()
            } else if model.checkIns.isEmpty {
                // Try one check-in before being asked to subscribe.
                FirstCheckInView()
            } else {
                PaywallView()
            }
        }
        // Rebuild the screens when newer content arrives, so they show it at once.
        .id(content.version)
        .animation(.default, value: model.hasOnboarded)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                model.refreshForNewDay()
                Task { await subscriptions.refreshEntitlement() }
                Task { await content.checkIfDue() }
            }
        }
        // Nurse app: a purchase from the snapshot or the personal paywall keeps the snapshot's plan (D.14).
        .onChange(of: subscriptions.hasAccess) { _, hasAccess in
            if hasAccess { model.accessGranted() }
        }
        // Nurse app: the Next shift widget shows the next shift only with access (docs/SHIFTBLOOM-POLISH.md part 2).
        .onChange(of: widgetAccess, initial: true) { _, access in
            if let access { model.setWidgetAccess(access) }
        }
        // Nurse app: a tap on the Next shift widget opens the Sleep tab, also on a cold launch.
        .onOpenURL { url in
            guard AppInfo.isNurse, WidgetLink.isSleep(url) else { return }
            PendingNotificationOpen.sleepTab = true
            NotificationCenter.default.post(name: .openSleepTab, object: nil)
        }
    }

    /// The access once the subscription has loaded (nil before), in the nurse app only.
    private var widgetAccess: Bool? {
        guard AppInfo.isNurse, !subscriptions.isLoading else { return nil }
        return subscriptions.hasAccess
    }
}

/// The Next shift widget's link: `shiftbloom://sleep`.
enum WidgetLink {
    static func isSleep(_ url: URL) -> Bool {
        url.scheme?.lowercased() == "shiftbloom" && url.host?.lowercased() == "sleep"
    }
}

/// Shown once, before the paywall: the first morning check-in, free.
struct FirstCheckInView: View {
    @State private var showingCheckIn = false

    private var description: String {
        guard AppInfo.isNurse else {
            return "Five quick questions about last night and yesterday. It takes about a minute, and it's free."
        }
        return FirstWeek.checkInDescription + " It takes about a minute, and it's free."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Spacer()
            Image(systemName: "sun.max")
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)
            Text("Try your first check-in")
                .font(.largeTitle.weight(.semibold))
            Text(description)
                .foregroundStyle(Theme.secondaryText)
            Spacer()
            Button("Start") { showingCheckIn = true }
                .buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
        .screenBackground()
        .sheet(isPresented: $showingCheckIn) {
            CheckInFlowView(isFirstFree: true)
        }
    }
}

enum MainTab: Hashable { case today, trends, outlook, library, settings }

struct MainTabView: View {
    @State private var tab: MainTab = .today

    var body: some View {
        TabView(selection: $tab) {
            HomeView()
                .tabItem { Label("Today", systemImage: "sun.max") }
                .tag(MainTab.today)
            TrendsView()
                .tabItem { Label("Trends", systemImage: "chart.xyaxis.line") }
                .tag(MainTab.trends)
            OutlookView()
                .tabItem { Label("Outlook", systemImage: "binoculars") }
                .tag(MainTab.outlook)
            LibraryView()
                .tabItem { Label("Library", systemImage: "book") }
                .tag(MainTab.library)
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(MainTab.settings)
        }
        .onReceive(NotificationCenter.default.publisher(for: .openTrends)) { _ in tab = .trends }
    }
}
