import StoreKit
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(SubscriptionManager.self) private var subscriptions

    @State private var exportDocument: JSONExportDocument?
    @State private var showingExporter = false
    @State private var confirmingDelete = false
    @State private var showingManage = false
    @State private var reminderDenied = false

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            Form {
                Section("Morning reminder") {
                    Toggle("Daily reminder", isOn: $model.reminderEnabled)
                    if model.reminderEnabled {
                        DatePicker("Time", selection: $model.reminderTime, displayedComponents: .hourAndMinute)
                    }
                    if reminderDenied {
                        Text("Notifications are turned off for Burnout Guard. You can allow them in the Settings app.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Label("Check-ins are stored only on this phone, in a file that is encrypted while the phone is locked and left out of iCloud backups.", systemImage: "lock.shield")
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
                    Link("Terms of use", destination: AppLinks.terms)
                    Link("Privacy policy", destination: AppLinks.privacy)
                }

                Section("About") {
                    NavigationLink("Our story") { FounderStoryView() }
                    WellnessDisclaimer()
                    SupportResources()
                }
            }
            .navigationTitle("Settings")
            .onChange(of: model.reminderEnabled) { _, enabled in updateReminder(enabled: enabled) }
            .onChange(of: model.reminderTime) { _, _ in updateReminder(enabled: model.reminderEnabled) }
            .manageSubscriptionsSheet(isPresented: $showingManage)
            .fileExporter(isPresented: $showingExporter, document: exportDocument,
                          contentType: .json, defaultFilename: "burnout-guard-export") { _ in
                exportDocument = nil
            }
            .confirmationDialog("Delete every check-in from this phone? This can't be undone.",
                                isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete all my data", role: .destructive) { model.deleteAllData() }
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
                        .foregroundStyle(.secondary)
                }
            }
            Section {
                Text(model.shareAnonymousInsights ? "Sharing is on." : "Sharing is off. Nothing leaves this phone.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Anonymous insights")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value).foregroundStyle(.secondary)
        }
    }
}

struct FounderStoryView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(FounderProfile.story, id: \.title) { screen in
                    Text(screen.title)
                        .font(.title2.weight(.semibold))
                    ForEach(screen.paragraphs, id: \.self) { Text($0) }
                }
                Text("— \(FounderProfile.byline)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle("Our story")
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
