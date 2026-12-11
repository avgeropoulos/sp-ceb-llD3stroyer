import SwiftUI

struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    /// The nurse app starts on page 1: its welcome is the sprouting one.
    @State private var page = AppInfo.isNurse ? 1 : 0
    @State private var wantsReminder = true
    @State private var reminderTime = Calendar.current.date(from: DateComponents(hour: 7, minute: 30)) ?? Date()

    /// Nurse app only: the animated welcome runs first, once (docs/SHIFTBLOOM-POLISH.md §1).
    @State private var showsSproutWelcome = AppInfo.isNurse

    private let lastPage = 4

    var body: some View {
        if showsSproutWelcome {
            // Shiftbloom's onboarding is the sprouting welcome only: the snapshot intro and its questions come
            // next, the reminder after the first check-in, and the founder story is in Settings
            // (docs/SHIFTBLOOM-FIRST-WEEK.md A.3).
            SproutWelcomeView { model.hasOnboarded = true }
        } else {
            pages
        }
    }

    private var pages: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                // Nurse app: the sprouting welcome replaces the static first page.
                if !AppInfo.isNurse {
                    welcome.tag(0)
                }
                story(FounderProfile.story[0], symbol: "stethoscope").tag(1)
                story(FounderProfile.story[1], symbol: "heart.text.square").tag(2)
                privacy.tag(3)
                reminder.tag(4)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button(page == lastPage ? "Get started" : "Continue") {
                if page < lastPage {
                    withAnimation { page += 1 }
                } else {
                    finish()
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
        }
        .screenBackground()
    }

    private var welcome: some View {
        OnboardingPage(symbol: "shield.lefthalf.filled", title: AppInfo.isNurse ? ShiftbloomGrowth.welcomeTitle : AppInfo.name,
                       illustration: .welcome) {
            if AppInfo.isNurse {
                Text(ShiftbloomGrowth.welcomeLine)
                Text("A few quick questions each day, whenever you wake up. Over time, the app notices patterns in your own answers and offers one gentle nudge a day.")
            } else {
                Text("A one-minute morning check-in for people with demanding jobs.")
                Text("Five quick questions each morning. Over time, the app notices patterns in your own answers and offers one gentle nudge a day.")
            }
        }
    }

    private func story(_ screen: FounderProfile.StoryScreen, symbol: String) -> some View {
        OnboardingPage(symbol: symbol, title: screen.title) {
            ForEach(screen.paragraphs, id: \.self) { Text($0) }
            Text("— \(FounderProfile.byline)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
        }
    }

    private var privacy: some View {
        OnboardingPage(symbol: "lock.shield", title: "Private by design") {
            Label("Your check-ins stay on this phone. No account, no cloud sync.", systemImage: "iphone")
            Label("The app downloads updates to its research and articles, and never sends anything about you.", systemImage: "arrow.down.circle")
            // Burnout Guard only: Shiftbloom has no insights setting (docs/SHIFTBLOOM-TRUST.md SB-03).
            if !AppInfo.isNurse {
                Label("Anonymous, aggregated insights are optional and off unless you turn them on.", systemImage: "hand.raised")
            }
            Label("You can export or delete everything at any time.", systemImage: "trash")
            WellnessDisclaimer()
                .padding(.top, 8)
        }
    }

    private var reminder: some View {
        OnboardingPage(symbol: "bell", title: AppInfo.isNurse ? "A daily reminder?" : "A morning reminder?") {
            Text("Check-ins work best at the same time each morning.")
            Toggle(AppInfo.isNurse ? "Remind me each day" : "Remind me each morning", isOn: $wantsReminder)
            if wantsReminder {
                DatePicker("Time", selection: $reminderTime, displayedComponents: .hourAndMinute)
            }
        }
    }

    private func finish() {
        model.reminderTime = reminderTime
        let hour = model.reminderHour
        let minute = model.reminderMinute
        if wantsReminder {
            Task {
                let allowed = await ReminderScheduler.requestPermission()
                model.reminderEnabled = allowed
                if allowed {
                    // Shiftbloom plans through the model, so this never races its roster and Time off planning.
                    if AppInfo.isNurse {
                        model.refreshMorningReminder()
                    } else {
                        await ReminderScheduler.scheduleMorningReminder(hour: hour, minute: minute)
                    }
                }
            }
        }
        model.hasOnboarded = true
    }
}

private struct OnboardingPage<Content: View>: View {
    let symbol: String
    let title: String
    /// Shiftbloom's art in place of the symbol (not at accessibility text sizes).
    var illustration: Illustration? = nil
    @ViewBuilder var content: Content

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var showsIllustration: Bool {
        illustration != nil && NurseIllustration.isShown(dynamicTypeSize)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                    .padding(.top, 48)
                Text(title)
                    .font(.largeTitle.weight(.semibold))
                content
                    .font(.body)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 28)
            .padding(.bottom, 60)
        }
    }

    @ViewBuilder private var header: some View {
        if let illustration, showsIllustration {
            NurseIllustration(kind: illustration, maxHeight: 180)
        } else {
            Image(systemName: symbol)
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)
        }
    }
}
