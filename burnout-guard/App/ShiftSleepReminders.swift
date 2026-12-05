import Foundation
import UserNotifications

/// The shift sleep planner's two reminders (docs/NURSE-HOOK.md part 3). Nurse app only.
/// Each one is a single local notification with a fixed id, so a new one replaces the old.
enum ShiftSleepReminder: String, CaseIterable {
    case caffeine, windDown

    var identifier: String {
        switch self {
        case .caffeine: return "shift-sleep-caffeine"
        case .windDown: return "shift-sleep-wind-down"
        }
    }

    /// The switch label on the planner screen.
    var switchLabel: String {
        switch self {
        case .caffeine: return "Remind me when to stop caffeine"
        case .windDown: return "Remind me to wind down"
        }
    }

    var title: String {
        switch self {
        case .caffeine: return "Last call for caffeine"
        case .windDown: return "Time to wind down"
        }
    }

    var body: String {
        switch self {
        case .caffeine: return "Stopping now protects your sleep after this shift."
        case .windDown: return "Sleep is in 30 minutes. Dim the lights and put your phone away."
        }
    }

    /// The plan row the reminder fires at.
    var item: ShiftSleepItemID {
        switch self {
        case .caffeine: return .caffeineCutoff
        case .windDown: return .windDown
        }
    }
}

enum ShiftSleepReminderResult: Equatable {
    case scheduled
    case passed
    case notAllowed

    /// The line under the switch, if any.
    var message: String? {
        switch self {
        case .scheduled: return nil
        case .passed: return "That time has passed."
        case .notAllowed: return "Couldn't set a reminder. Notifications may be turned off."
        }
    }
}

extension ReminderScheduler {
    /// Schedules one reminder at `date`, replacing any earlier one of the same kind.
    /// Skipped if the time has passed or notifications are not allowed.
    static func scheduleShiftSleepReminder(_ reminder: ShiftSleepReminder, at date: Date,
                                           now: Date = Date()) async -> ShiftSleepReminderResult {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [reminder.identifier])
        guard date > now else { return .passed }
        guard await requestPermission() else { return .notAllowed }
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.body = reminder.body
        content.sound = .default
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        do {
            try await center.add(UNNotificationRequest(identifier: reminder.identifier, content: content, trigger: trigger))
            return .scheduled
        } catch {
            return .notAllowed
        }
    }

    static func cancelShiftSleepReminder(_ reminder: ShiftSleepReminder) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [reminder.identifier])
    }

    static func cancelShiftSleepReminders() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: ShiftSleepReminder.allCases.map(\.identifier))
    }
}
