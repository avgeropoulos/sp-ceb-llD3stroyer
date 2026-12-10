import Foundation
import UserNotifications

// Nurse app only (docs/NURSE-TOOLS.md part 2): reminders before a licence or certification expires,
// at 9:00 on the days the engine gives (90, 30 and 7 days before). Local notifications only.
// iOS keeps at most 64 pending notifications per app, so the soonest 12 are scheduled
// (NurseTools.reminderPlan) and the list is replaced whenever credentials change or the Learn tab opens.

extension ReminderScheduler {
    /// Replaces every reminder set earlier for credentials with these. Returns false if notifications are not allowed.
    static func scheduleCredentialReminders(_ reminders: [CredentialReminder]) async -> Bool {
        let center = UNUserNotificationCenter.current()
        await removeCredentialReminders(center)
        guard !reminders.isEmpty else { return true }
        guard await requestPermission() else { return false }
        for reminder in reminders {
            let content = UNMutableNotificationContent()
            content.title = reminder.title
            content.body = reminder.body
            content.sound = .default
            var parts = DateComponents(year: reminder.date.year, month: reminder.date.month, day: reminder.date.day)
            parts.hour = CredentialText.reminderHour
            parts.minute = 0
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            let request = UNNotificationRequest(identifier: reminder.identifier, content: content, trigger: trigger)
            do {
                try await center.add(request)
            } catch {
                return false
            }
        }
        return true
    }

    static func cancelCredentialReminders() {
        Task { await removeCredentialReminders(UNUserNotificationCenter.current()) }
    }

    /// Every pending request whose id starts with the credential prefix.
    private static func removeCredentialReminders(_ center: UNUserNotificationCenter) async {
        let pending: [UNNotificationRequest] = await center.pendingNotificationRequests()
        let ids: [String] = pending.map(\.identifier).filter { $0.hasPrefix(CredentialReminder.idPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }
}
