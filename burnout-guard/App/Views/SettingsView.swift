import StoreKit
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(SubscriptionManager.self) private var subscriptions

    @State private var exportDocument: JSONExportDocument?
    @State private var showingExporter = false
    @State private var confirmingDelete = false
    @State private var showingManage = false
    @State private var reminderDenied = false
    @State private var showingRedeem = false
    @Environment(ContentUpdater.self) private var content
    @State private var contentMessage: String?
    @State private var checkingContent = false

    private var privacyNote: String {
        let stored: String = AppInfo.isNurse ? "Check-ins and burnout map answers are" : "Check-ins are"
        return "\(stored) stored only on this phone, in a file that is encrypted while the phone is locked and left out of iCloud backups. The app downloads updates to its research and articles. It never sends your check-ins or anything about you."
    }

    /// Nurse app: Settings is pushed from a header's gear, inside that tab's navigation stack.
    private let pushed: Bool

    init(pushed: Bool = false) {
        self.pushed = pushed
    }

    var body: some View {
        if pushed {
            settingsForm
                .toolbar(.visible, for: .navigationBar)
        } else {
            NavigationStack {
                settingsForm
            }
        }
    }

    private var settingsForm: some View {
        @Bindable var model = model
        return Form {
            Section("Morning reminder") {
                Toggle("Daily reminder", isOn: $model.reminderEnabled)
                if model.reminderEnabled {
                    DatePicker("Time", selection: $model.reminderTime, displayedComponents: .hourAndMinute)
                }
                Toggle("Sunday week in review", isOn: $model.weeklyRecapEnabled)
                if reminderDenied {
                    Text("Notifications are turned off for Burnout Guard. You can allow them in the Settings app.")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                }
            }

            if AppInfo.isNurse && subscriptions.hasAccess {
                CareGoalSettingsSection()
            }

            Section {
                Label(privacyNote, systemImage: "lock.shield")
                    .font(.footnote)
                Toggle("Share anonymous insights", isOn: $model.shareAnonymousInsights)
                NavigationLink("What would be shared") { InsightsPreviewView() }
                Button("Export my data") {
                    exportDocument = JSONExportDocument(data: model.exportData())
                    showingExporter = true
                }
                Button("Delete all my data", role: .destructive) { confirmingDelete = true }
            } header: {
                Text("Privacy")
            } footer: {
                Text("Anonymous insights are optional and off by default. They never include your name, your device, or individual check-ins.")
            }

            Section("Subscription") {
                Button("Manage subscription") { showingManage = true }
                Button("Restore purchases") { Task { await subscriptions.restore() } }
                Button("Redeem a code") { showingRedeem = true }
                Link("Terms of use", destination: AppLinks.terms)
                Link("Privacy policy", destination: AppLinks.privacy)
            }

            Section {
                if let mail = URL(string: "mailto:\(AppLinks.teamsEmail)?subject=\(AppInfo.name.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "Burnout%20Guard")%20for%20our%20team") {
                    Link("Bring \(AppInfo.name) to your team", destination: mail)
                }
            } footer: {
                Text("Team plans are being set up. Employers would only ever see group summaries from people who opt in, never anyone's own check-ins.")
            }

            if AppInfo.isNurse {
                Section { InviteFriendRow() }
            }

            Section("About") {
                NavigationLink(FounderStoryView.title) { FounderStoryView() }
                NavigationLink("Sources") { SourcesView() }
                if let feedback = feedbackURL {
                    Link("Send feedback", destination: feedback)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Content version \(content.version)")
                    if let checked = content.lastChecked {
                        Text("Checked \(checked.formatted(.relative(presentation: .named)))")
                            .font(.footnote)
                            .foregroundStyle(Theme.secondaryText)
                    }
                    if let contentMessage {
                        Text(contentMessage)
                            .font(.footnote)
                            .foregroundStyle(Theme.accent)
                    }
                }
                Button(checkingContent ? "Checking..." : "Check for updates") {
                    checkingContent = true
                    Task {
                        switch await content.check() {
                        case .updated: contentMessage = "Updated to the latest research and articles."
                        case .alreadyLatest: contentMessage = "You have the latest content."
                        case .failed: contentMessage = "Couldn't check right now. Try again later."
                        }
                        checkingContent = false
                    }
                }
                .disabled(checkingContent)
                if let update = content.appUpdate {
                    Link("\(update.message) Update in the App Store", destination: update.storeURL)
                } else {
                    Text("App version \(ContentUpdater.installedVersion)")
                        .foregroundStyle(Theme.secondaryText)
                }
                WellnessDisclaimer()
                SupportResources()
            }
        }
        .navigationTitle("Settings")
        .onChange(of: model.reminderEnabled) { _, enabled in updateReminder(enabled: enabled) }
        .onChange(of: model.reminderTime) { _, _ in updateReminder(enabled: model.reminderEnabled) }
        .manageSubscriptionsSheet(isPresented: $showingManage)
        .offerCodeRedemption(isPresented: $showingRedeem)
        .navigationDestination(for: EvidenceLink.self) { SourceDetailView(entryID: $0.id) }
        .onChange(of: model.weeklyRecapEnabled) { _, enabled in updateRecap(enabled: enabled) }
        .fileExporter(isPresented: $showingExporter, document: exportDocument,
                      contentType: .json, defaultFilename: "burnout-guard-export") { _ in
            exportDocument = nil
        }
        .confirmationDialog("Delete every check-in from this phone? This can't be undone.",
                            isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete all my data", role: .destructive) { model.deleteAllData() }
        }
    }

    /// An email to the support address with the app and iOS version only, nothing about the user.
    private var feedbackURL: URL? {
        let links = ContentLibrary.current.links
        let address = links.supportEmail ?? links.teamsEmail
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        let os = UIDevice.current.systemVersion
        let body = "\n\nApp: iOS \(ContentUpdater.installedVersion) (build \(build)), iOS \(os)"
        var parts = URLComponents()
        parts.scheme = "mailto"
        parts.path = address
        parts.queryItems = [URLQueryItem(name: "subject", value: "\(AppInfo.name) feedback"),
                            URLQueryItem(name: "body", value: body)]
        return parts.url
    }

    private func updateRecap(enabled: Bool) {
        Task {
            guard enabled else {
                ReminderScheduler.cancelWeeklyRecap()
                return
            }
            if await ReminderScheduler.requestPermission() {
                reminderDenied = false
                await ReminderScheduler.scheduleWeeklyRecap()
            } else {
                reminderDenied = true
                model.weeklyRecapEnabled = false
            }
        }
    }

    private func updateReminder(enabled: Bool) {
        let hour = model.reminderHour
        let minute = model.reminderMinute
        Task {
            guard enabled else {
                ReminderScheduler.cancelMorningReminder()
                return
            }
            if await ReminderScheduler.requestPermission() {
                reminderDenied = false
                await ReminderScheduler.scheduleMorningReminder(hour: hour, minute: minute)
            } else {
                reminderDenied = true
                model.reminderEnabled = false
            }
        }
    }
}

/// Shows the exact weekly summary that opting in would share.
struct InsightsPreviewView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                Text("If you opt in, at most one summary like this is shared per week. It has no name, account, device identifier, location, or individual check-ins. Averages are rounded and counts are given as ranges.")
                    .font(.footnote)
            }
            Section("Optional: your field") {
                Picker("Field", selection: $model.professionalField) {
                    Text("Prefer not to say").tag("")
                    ForEach(ProfessionalField.allCases, id: \.rawValue) { Text($0.rawValue).tag($0.rawValue) }
                }
            }
            Section("This week's summary") {
                if let insight = model.insightPreview {
                    row("Week", insight.week)
                    row("Field", insight.field ?? "Not shared")
                    row("Check-ins", insight.checkInRange)
                    row("Average sleep", "\(insight.averageSleep)")
                    row("Average energy", "\(insight.averageEnergy)")
                    row("Average mood", "\(insight.averageMood)")
                    row("Days with downtime", insight.downtimeRange)
                } else {
                    Text("Nothing would be shared yet. A week needs at least 4 check-ins.")
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            Section {
                Text(model.shareAnonymousInsights ? "Sharing is on." : "Sharing is off. Nothing leaves this phone.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .navigationTitle("Anonymous insights")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value).foregroundStyle(Theme.secondaryText)
        }
    }
}

struct FounderStoryView: View {
    /// Shiftbloom: "Why Shiftbloom exists", moved here from onboarding (docs/SHIFTBLOOM-FIRST-WEEK.md A.3).
    static var title: String { AppInfo.isNurse ? FirstWeek.founderStoryTitle : "Our story" }

    /// Shiftbloom writes the founder's name without a dash before it.
    private var byline: String { AppInfo.isNurse ? FounderProfile.byline : "\u{2014} \(FounderProfile.byline)" }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(FounderProfile.story, id: \.title) { screen in
                    Text(screen.title)
                        .font(.title2.weight(.semibold))
                    ForEach(screen.paragraphs, id: \.self) { Text($0) }
                }
                Text(byline)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle(Self.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct JSONExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
