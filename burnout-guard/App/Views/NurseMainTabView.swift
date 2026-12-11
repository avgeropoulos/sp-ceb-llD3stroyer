import Observation
import SwiftUI

// Shiftbloom's five tabs (docs/NURSE-NAV.md §1). Each tab has one job and one
// colour; Settings opens from the gear in every tab's header. Burnout Guard keeps
// MainTabView unchanged. Bodies are kept small so the type checker stays fast.

/// The two pages of Insights.
enum InsightsPage: Hashable {
    case trends, outlook
}

/// Which tab shows, and which Insights page was last picked (kept while the app runs).
@Observable
final class NurseNavigation {
    var tab: NurseSection = .today
    var insightsPage: InsightsPage = .trends
    /// The Three good things entry sheet (docs/NURSE-SHIFTS.md part 2), opened from My plan,
    /// the Today row or the evening reminder.
    var writingGoodThings = false
    /// The first session's free look without a subscription (docs/SHIFTBLOOM-FIRST-WEEK.md E.20): Today
    /// leaves out care points, and leaving Today brings up the paywall.
    let firstSession: Bool

    init(firstSession: Bool = false) {
        self.firstSession = firstSession
    }
}

extension NurseSection {
    var tabSymbol: String {
        switch self {
        case .today: return "sun.max"
        case .plan: return "heart"
        case .sleep: return "moon"
        case .insights: return "chart.line.uptrend.xyaxis"
        case .learn: return "book"
        }
    }
}

struct NurseMainTabView: View {
    @Environment(AppModel.self) private var model
    @State private var navigation: NurseNavigation
    /// The free look after the free first check-in: no care points, and no subscriber's progress.
    private let firstSession: Bool

    @MainActor
    init(firstSession: Bool = false) {
        self.firstSession = firstSession
        _navigation = State(initialValue: NurseNavigation(firstSession: firstSession))
        // Unselected tabs use the secondary text colour; the selected one uses its tab's ink.
        UITabBar.appearance().unselectedItemTintColor = Theme.uiSecondaryText
    }

    private var errorShown: Binding<Bool> {
        Binding<Bool>(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )
    }

    var body: some View {
        NurseTabs(navigation: navigation)
            .environment(navigation)
            .onReceive(NotificationCenter.default.publisher(for: .openTrends)) { _ in
                navigation.insightsPage = .trends
                navigation.tab = .insights
            }
            .onReceive(NotificationCenter.default.publisher(for: .openSleepTab)) { _ in
                PendingNotificationOpen.sleepTab = false
                navigation.tab = .sleep
            }
            // The Next shift widget was tapped before the tabs were showing (docs/SHIFTBLOOM-POLISH.md part 2).
            .onAppear(perform: openSleepIfPending)
            .onReceive(NotificationCenter.default.publisher(for: .openThreeGoodThings)) { _ in
                openGoodThingsIfPending()
            }
            .onAppear(perform: openGoodThingsIfPending)
            // Care points (docs/NURSE-PROGRESS.md): only while the subscriber's tabs show, not in the free look.
            .onAppear(perform: appear)
            .onDisappear(perform: disappear)
            // Leaving Today in the free look ends it (docs/SHIFTBLOOM-FIRST-WEEK.md E.20).
            .onChange(of: navigation.tab) { _, tab in
                if firstSession && tab != .today { model.endFreeLook() }
            }
            .modifier(CareCelebrationVisibility())
            .alert("Something went wrong", isPresented: errorShown) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(model.errorMessage ?? "")
            }
    }

    private func appear() {
        if !firstSession { model.activateProgress() }
    }

    private func disappear() {
        if !firstSession { model.deactivateProgress() }
    }

    private func openSleepIfPending() {
        guard PendingNotificationOpen.sleepTab else { return }
        PendingNotificationOpen.sleepTab = false
        navigation.tab = .sleep
    }

    /// The Three good things reminder was tapped: My plan, with the entry screen open.
    private func openGoodThingsIfPending() {
        guard PendingNotificationOpen.threeGoodThings else { return }
        PendingNotificationOpen.threeGoodThings = false
        navigation.tab = .plan
        navigation.writingGoodThings = true
    }
}

private struct NurseTabs: View {
    @Bindable var navigation: NurseNavigation

    var body: some View {
        TabView(selection: $navigation.tab) {
            NurseTodayView()
                .tint(Theme.accent)
                .tabItem { Label("Today", systemImage: NurseSection.today.tabSymbol) }
                .tag(NurseSection.today)
            NursePlanView()
                .tint(Theme.accent)
                .tabItem { Label("My plan", systemImage: NurseSection.plan.tabSymbol) }
                .tag(NurseSection.plan)
            NurseSleepView()
                .tint(Theme.accent)
                .tabItem { Label("Sleep", systemImage: NurseSection.sleep.tabSymbol) }
                .tag(NurseSection.sleep)
            NurseInsightsView()
                .tint(Theme.accent)
                .tabItem { Label("Insights", systemImage: NurseSection.insights.tabSymbol) }
                .tag(NurseSection.insights)
            NurseLearnView()
                .tint(Theme.accent)
                .tabItem { Label("Learn", systemImage: NurseSection.learn.tabSymbol) }
                .tag(NurseSection.learn)
        }
        // The selected tab's icon and label use that tab's ink.
        .tint(Theme.ink(navigation.tab))
        .sheet(isPresented: $navigation.writingGoodThings) {
            ThreeGoodThingsEntrySheet()
        }
    }
}

// MARK: - The section header

/// A band in the tab's tint at the top of the scrolling content: the title and the gear,
/// a subtitle, and the tab's illustration on the right (left out at accessibility sizes).
struct NurseSectionHeader: View {
    let section: NurseSection
    let title: String
    let subtitle: String
    var illustration: Illustration?
    /// In a List the band is inset, so every corner is rounded and it does not reach the top edge.
    var inList: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            NurseHeaderTitleRow(section: section, title: title)
            NurseHeaderSubtitleRow(subtitle: subtitle, illustration: illustration)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(NurseHeaderBand(color: Theme.tint(section), inList: inList))
    }
}

private struct NurseHeaderTitleRow: View {
    let section: NurseSection
    let title: String

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(title)
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Theme.text)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            SettingsGearLink(section: section)
        }
    }
}

private struct NurseHeaderSubtitleRow: View {
    let subtitle: String
    let illustration: Illustration?

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            if let illustration {
                NurseHeaderArt(kind: illustration)
            }
        }
    }
}

/// The tab's illustration at about 72 high. Decorative, and left out at accessibility sizes.
private struct NurseHeaderArt: View {
    let kind: Illustration
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if NurseIllustration.isShown(dynamicTypeSize) {
            Image(kind.assetName)
                .resizable()
                .scaledToFit()
                .frame(height: 72)
                .accessibilityHidden(true)
        }
    }
}

private struct NurseHeaderBand: View {
    let color: Color
    let inList: Bool

    var body: some View {
        if inList {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(color)
        } else {
            UnevenRoundedRectangle(bottomLeadingRadius: 24, bottomTrailingRadius: 24, style: .continuous)
                .fill(color)
                .ignoresSafeArea(edges: .top)
        }
    }
}

/// The gear at the top right of every header: opens Settings as a pushed screen.
struct SettingsGearLink: View {
    let section: NurseSection

    var body: some View {
        NavigationLink {
            SettingsView(pushed: true)
        } label: {
            Image(systemName: "gearshape")
                .font(.title2)
                .foregroundStyle(Theme.ink(section))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Settings")
    }
}

// MARK: - Shared pieces

/// A card's small heading, in the tab's ink.
struct NurseEyebrow: View {
    let text: String
    let section: NurseSection

    var body: some View {
        Text(text)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.ink(section))
            .accessibilityAddTraits(.isHeader)
    }
}

/// A tab's scrolling page: the header band at the top, then the cards with the usual margins.
struct NurseTabPage<Content: View>: View {
    let header: NurseSectionHeader
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                VStack(alignment: .leading, spacing: 16) {
                    content
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .screenBackground()
        .toolbar(.hidden, for: .navigationBar)
    }
}
