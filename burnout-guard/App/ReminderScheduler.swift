import Foundation
import UserNotifications

/// Local notifications only. Nothing is sent to a server to schedule these.
enum ReminderScheduler {
    private static let morningID = "morning-check-in"
    private static let lunchID = "lunch-break"

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Repeats every day at the chosen time.
    static func scheduleMorningReminder(hour: Int, minute: Int) async {
        let content = UNMutableNotificationContent()
        content.title = "Morning check-in"
        content.body = "Five quick questions. About a minute."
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
}
