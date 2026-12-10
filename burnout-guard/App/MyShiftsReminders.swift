import Foundation
import UserNotifications

// Nurse app only (docs/NURSE-SHIFTS.md): the reminders before each shift in My shifts, and the
// Three good things evening reminder. Local notifications only; nothing is sent to a server.

extension Notification.Name {
    /// The Three good things reminder was tapped: open the entry screen.
    static let openThreeGoodThings = Notification.Name("BurnoutGuardOpenThreeGoodThings")
}

/// A tap that arrived before the nurse tabs were showing (a cold launch from the notification).
/// Only read and written on the main thread.
enum PendingNotificationOpen {
    static var threeGoodThings = false
    /// The Next shift widget was tapped (`shiftbloom://sleep`): open the Sleep tab.
    static var sleepTab = false
}

extension ReminderScheduler {
    // MARK: - My shifts

    /// Fixed ids, one per day (yesterday's night shift and the 14-day strip) and reminder, apart from the planner's two
    /// single reminders ("shift-sleep-caffeine", "shift-sleep-wind-down").
    static let myShiftsCaffeinePrefix = "my-shifts-caffeine-"
    static let myShiftsWindDownPrefix = "my-shifts-wind-down-"

    static var allMyShiftsIdentifiers: [String] {
        ShiftRoster.reminderDays.flatMap { day in
            [myShiftsCaffeinePrefix + String(day), myShiftsWindDownPrefix + String(day)]
        }
    }

    static func myShiftsIdentifier(_ moment: ShiftReminderMoment) -> String {
        let prefix: String = moment.item == .caffeineCutoff ? myShiftsCaffeinePrefix : myShiftsWindDownPrefix
        return prefix + String(moment.day)
    }

    /// Replaces every reminder set earlier by "Remind me before each shift" with these.
    /// Returns false if notifications are not allowed.
    static func scheduleMyShiftsReminders(_ moments: [ShiftReminderMoment]) async -> Bool {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: allMyShiftsIdentifiers)
        guard !moments.isEmpty else { return true }
        guard await requestPermission() else { return false }
        for moment in moments {
            let reminder: ShiftSleepReminder = moment.item == .caffeineCutoff ? .caffeine : .windDown
            let content = UNMutableNotificationContent()
            content.title = reminder.title
            content.body = reminder.body
            content.sound = .default
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: moment.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            let request = UNNotificationRequest(identifier: myShiftsIdentifier(moment), content: content, trigger: trigger)
            do {
                try await center.add(request)
            } catch {
                return false
            }
        }
        return true
    }

    static func cancelMyShiftsReminders() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: allMyShiftsIdentifiers)
    }

    // MARK: - Three good things

    static let threeGoodThingsID = "three-good-things"
    /// Nurse app: one reminder a day instead of the daily repeat, when the roster moves or skips some days
    /// (docs/SHIFTBLOOM-FIRST-WEEK.md B.6).
    static let threeGoodThingsDayPrefix = "three-good-things-day-"

    private static var allThreeGoodThingsIdentifiers: [String] {
        [threeGoodThingsID] + (0..<FirstWeek.reminderDays).map { "\(threeGoodThingsDayPrefix)\($0)" }
    }

    private static func threeGoodThingsContent() -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = ThreeGoodThings.notificationTitle
        content.body = ThreeGoodThings.notificationBody
        content.sound = .default
        content.userInfo = ["open": "threeGoodThings"]
        return content
    }

    /// Every day at the chosen time. Tapping it opens the entry screen. Returns false if not allowed.
    static func scheduleThreeGoodThingsReminder(hour: Int, minute: Int) async -> Bool {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: allThreeGoodThingsIdentifiers)
        guard await requestPermission() else { return false }
        let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: hour, minute: minute), repeats: true)
        do {
            try await center.add(UNNotificationRequest(identifier: threeGoodThingsID, content: threeGoodThingsContent(),
                                                       trigger: trigger))
            return true
        } catch {
            return false
        }
    }

    /// One reminder at each date (at most one a day, for the next 7 days), replacing the daily repeat.
    static func scheduleThreeGoodThingsReminders(at dates: [Date]) async -> Bool {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: allThreeGoodThingsIdentifiers)
        guard await requestPermission() else { return false }
        for (index, date) in dates.prefix(FirstWeek.reminderDays).enumerated() {
            let parts: DateComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: "\(threeGoodThingsDayPrefix)\(index)",
                                                        content: threeGoodThingsContent(), trigger: trigger))
        }
        return true
    }

    static func cancelThreeGoodThingsReminder() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: allThreeGoodThingsIdentifiers)
    }
}
