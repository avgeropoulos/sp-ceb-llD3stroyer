#if NURSE
import EventKit
import Foundation

// Nurse app only (docs/NURSE-CALENDAR.md part 1): reads the phone's calendar to find shifts.
// Read only, and only when the user taps "Import from your calendar". Event titles are kept in
// memory for the preview and never stored. Nothing is sent anywhere.

/// One calendar the user can tick.
struct CalendarChoice: Identifiable, Equatable {
    let id: String
    let title: String
    let source: String
}

@MainActor
final class CalendarReader {
    private let store = EKEventStore()

    enum Access { case granted, denied, notAsked }

    static var access: Access {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: return .granted
        case .notDetermined: return .notAsked
        default: return .denied
        }
    }

    /// Asks for full read access (iOS 17), with the reason in the app's Info.plist.
    func requestAccess() async -> Bool {
        do {
            return try await store.requestFullAccessToEvents()
        } catch {
            return false
        }
    }

    /// The calendars that hold events, sorted by account then name.
    func calendars() -> [CalendarChoice] {
        store.calendars(for: .event)
            .map { CalendarChoice(id: $0.calendarIdentifier, title: $0.title, source: $0.source?.title ?? "") }
            .sorted { ($0.source, $0.title) < ($1.source, $1.title) }
    }

    /// Events in the chosen calendars that touch today .. today + 13, in local time.
    func events(calendarIds: Set<String>, now: Date = Date()) -> [CalendarEvent] {
        let chosen: [EKCalendar] = store.calendars(for: .event).filter { calendarIds.contains($0.calendarIdentifier) }
        guard !chosen.isEmpty else { return [] }
        let calendar = Calendar.current
        let start: Date = calendar.startOfDay(for: now)
        let end: Date = calendar.date(byAdding: .day, value: NurseCalendar.importDays, to: start)
            ?? start.addingTimeInterval(Double(NurseCalendar.importDays) * 86_400)
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: chosen)
        return store.events(matching: predicate).map { event in
            CalendarEvent(title: event.title ?? "", start: event.startDate, end: event.endDate,
                          allDay: event.isAllDay, calendar: calendar)
        }
    }
}
#endif
