import Foundation

/// A reminder's time in the phone's own 12- or 24-hour format: "12:30 PM" or "12:30", "9:00 AM" or "09:00"
/// (docs/SHIFTBLOOM-TRUST.md SB-06a). No reminder sentence hard-codes a time.
enum ReminderTimeText {
    static func string(hour: Int, minute: Int, now: Date = Date(), calendar: Calendar = .current) -> String {
        let date: Date = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: now) ?? now
        return date.formatted(Date.FormatStyle().hour().minute())
    }
}
