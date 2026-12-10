import Foundation
import UserNotifications

/// Local notifications only. Nothing is sent to a server to schedule these.
enum ReminderScheduler {
    private static let morningID = "morning-check-in"
    private static let lunchID = "lunch-break"
    private static let recapID = "weekly-recap"
    private static let trialID = "trial-ending"

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Repeats every day at the chosen time.
    static func scheduleMorningReminder(hour: Int, minute: Int) async {
        let content = UNMutableNotificationContent()
        content.title = AppInfo.isNurse ? "Time for your check-in" : "Morning check-in"
        content.body = AppInfo.isNurse ? "A few quick questions. About a minute." : "Five quick questions. About a minute."
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: hour, minute: minute), repeats: true)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [morningID])
        try? await center.add(UNNotificationRequest(identifier: morningID, content: content, trigger: trigger))
    }

    static func cancelMorningReminder() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [morningID])
    }

    /// One reminder at 12:30 today. Returns false if it's already past that
    /// time or notifications aren't allowed.
    static func scheduleLunchReminder(now: Date = Date()) async -> Bool {
        let calendar = Calendar.current
        guard let lunch = calendar.date(bySettingHour: 12, minute: 30, second: 0, of: now), lunch > now else {
            return false
        }
        guard await requestPermission() else { return false }
        let content = UNMutableNotificationContent()
        content.title = "Lunch break"
        content.body = "Time to step away for a few minutes."
        content.sound = .default
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: lunch)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [lunchID])
        do {
            try await center.add(UNNotificationRequest(identifier: lunchID, content: content, trigger: trigger))
            return true
        } catch {
            return false
        }
    }

    /// Sundays at 18:00: "Your week in review". Opens the Trends tab.
    static func scheduleWeeklyRecap() async {
        let content = UNMutableNotificationContent()
        content.title = "Your week in review"
        content.body = "See how your week went in Trends."
        content.sound = .default
        content.userInfo = ["open": "trends"]
        let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: 18, minute: 0, weekday: 1), repeats: true)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [recapID])
        try? await center.add(UNNotificationRequest(identifier: recapID, content: content, trigger: trigger))
    }

    static func cancelWeeklyRecap() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [recapID])
    }

    /// Two days before a 7-day free trial ends (5 days after it starts).
    static func scheduleTrialReminder(trialStart: Date) async {
        let fireDate = trialStart.addingTimeInterval(5 * 86_400)
        guard fireDate > Date() else { return }
        let content = UNMutableNotificationContent()
        content.title = "Your free trial ends in 2 days"
        content.body = "You can keep going or cancel in your subscription settings."
        content.sound = .default
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [trialID])
        try? await center.add(UNNotificationRequest(identifier: trialID, content: content, trigger: trigger))
    }

    /// Nurse edition: one reminder a few hours from now to take a break on shift. Returns when it will fire.
    static func scheduleBreakReminder(inHours hours: Double = 4) async -> Date? {
        await scheduleBreakReminder(at: Date().addingTimeInterval(hours * 3600))
    }

    /// Nurse edition: the break reminder at a set time, such as 4 hours into the next shift
    /// (docs/SHIFTBLOOM-FIRST-WEEK.md B.5). Returns when it will fire, or nil if it couldn't be set.
    static func scheduleBreakReminder(at date: Date) async -> Date? {
        let interval: TimeInterval = date.timeIntervalSinceNow
        guard interval > 0, await requestPermission() else { return nil }
        let content = UNMutableNotificationContent()
        content.title = "Time for a break"
        content.body = "If you can, step away for a few minutes: food, water, a breath."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        do {
            try await UNUserNotificationCenter.current().add(
                UNNotificationRequest(identifier: "break-reminder", content: content, trigger: trigger))
            return date
        } catch {
            return nil
        }
    }

    static func cancelTrialReminder() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [trialID])
    }
}
