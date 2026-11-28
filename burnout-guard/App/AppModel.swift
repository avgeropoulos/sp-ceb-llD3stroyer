import Foundation
import Observation

/// App-wide state. All of it lives on this device: check-ins in a protected
/// file (see CheckInStore), preferences in UserDefaults.
@MainActor
@Observable
final class AppModel {
    private enum Keys {
        static let onboarded = "hasOnboarded"
        static let shareInsights = "shareAnonymousInsights"
        static let field = "professionalField"
        static let reminderEnabled = "reminderEnabled"
        static let reminderHour = "reminderHour"
        static let reminderMinute = "reminderMinute"
    }

    @ObservationIgnored private let store: CheckInStore
    @ObservationIgnored private let defaults: UserDefaults

    private(set) var checkIns: [CheckIn] = []
    private(set) var report: TrendReport
    private(set) var todaysNudge: Nudge?
    private(set) var today: DayKey
    var errorMessage: String?

    var hasOnboarded: Bool { didSet { defaults.set(hasOnboarded, forKey: Keys.onboarded) } }
    /// Off unless the user turns it on.
    var shareAnonymousInsights: Bool { didSet { defaults.set(shareAnonymousInsights, forKey: Keys.shareInsights) } }
    var professionalField: String { didSet { defaults.set(professionalField, forKey: Keys.field) } }
    var reminderEnabled: Bool { didSet { defaults.set(reminderEnabled, forKey: Keys.reminderEnabled) } }
    var reminderHour: Int { didSet { defaults.set(reminderHour, forKey: Keys.reminderHour) } }
    var reminderMinute: Int { didSet { defaults.set(reminderMinute, forKey: Keys.reminderMinute) } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let url = (try? CheckInStore.defaultFileURL())
            ?? FileManager.default.temporaryDirectory.appendingPathComponent("checkins.json")
        store = CheckInStore(fileURL: url)
        let now = DayKey(Date())
        today = now
        report = TrendAnalyzer.report(checkIns: [], today: now)
        hasOnboarded = defaults.bool(forKey: Keys.onboarded)
        shareAnonymousInsights = defaults.bool(forKey: Keys.shareInsights)
        professionalField = defaults.string(forKey: Keys.field) ?? ""
        reminderEnabled = defaults.bool(forKey: Keys.reminderEnabled)
        reminderHour = defaults.object(forKey: Keys.reminderHour) as? Int ?? 7
        reminderMinute = defaults.object(forKey: Keys.reminderMinute) as? Int ?? 30

        do {
            try store.load()
        } catch {
            errorMessage = "Your saved check-ins couldn't be read."
        }
        reload()
    }

    var todaysCheckIn: CheckIn? {
        checkIns.last { $0.day == today }
    }

    var reminderTime: Date {
        get {
            Calendar.current.date(from: DateComponents(hour: reminderHour, minute: reminderMinute)) ?? Date()
        }
        set {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            reminderHour = parts.hour ?? 7
            reminderMinute = parts.minute ?? 30
        }
    }

    /// The exact summary that would be shared this week if the user opted in.
    var insightPreview: AnonymousWeeklyInsight? {
        AnonymousWeeklyInsight.build(checkIns: checkIns, today: today,
                                     field: professionalField.isEmpty ? nil : professionalField)
    }

    func refreshForNewDay() {
        let now = DayKey(Date())
        if now != today {
            today = now
            reload()
        }
    }

    func saveCheckIn(sleep: Int, energy: Int, mood: Int, bodySignals: Set<BodySignal>, hadDowntime: Bool) {
        let checkIn = CheckIn(day: today, sleep: sleep, energy: energy, mood: mood,
                              bodySignals: bodySignals, hadDowntime: hadDowntime)
        do {
            try store.save(checkIn)
            let fresh = TrendAnalyzer.report(checkIns: store.data.checkIns, today: today)
            // One nudge per day: editing today's answers keeps the nudge already shown.
            if store.nudge(on: today) == nil {
                let nudge = NudgeEngine.nudge(for: fresh, recentNudgeIDs: store.recentNudgeIDs(before: today))
                try store.setNudge(nudge, on: today)
            }
        } catch {
            errorMessage = "Your check-in couldn't be saved. Please try again."
        }
        reload()
        if shareAnonymousInsights, let insight = insightPreview {
            Task { await InsightsUploader.sendIfNeeded(insight) }
        }
    }

    func deleteAllData() {
        do {
            try store.deleteAll()
        } catch {
            errorMessage = "Your data couldn't be deleted. Please try again."
        }
        reload()
    }

    func exportData() -> Data {
        (try? store.exportJSON()) ?? Data("{}".utf8)
    }

    private func reload() {
        checkIns = store.data.checkIns
        report = TrendAnalyzer.report(checkIns: checkIns, today: today)
        todaysNudge = store.nudge(on: today)
    }
}
