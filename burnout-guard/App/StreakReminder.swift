import Foundation
import UserNotifications

// Nurse app only (docs/NURSE-PROGRESS.md §6): the optional streak reminder at 19:00. iOS can't
// check the streak when it fires, so AppModel sets a one-shot for today only while it is due
// (a streak, and no points yet today) and takes it back as soon as today earns points.
// Local notifications only; nothing is sent to a server.

extension ReminderScheduler {
    static let streakReminderID = "care-streak-reminder"

    /// One notification at `date` (today at 19:00), replacing any earlier one.
    static func scheduleStreakReminder(at date: Date, title: String, body: String) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let parts: DateComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [streakReminderID])
        try? await center.add(UNNotificationRequest(identifier: streakReminderID, content: content, trigger: trigger))
    }

    static func cancelStreakReminder() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [streakReminderID])
    }
}
