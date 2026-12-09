import XCTest
@testable import BurnoutGuardCore

/// Shiftbloom's iOS Next shift widget file (docs/SHIFTBLOOM-POLISH.md part 2).
final class NextShiftWidgetDataTests: XCTestCase {
    private func chicago() throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/Chicago"))
        return calendar
    }

    private func roster() -> [RosterShift] {
        [RosterShift(date: DayKey(year: 2026, month: 12, day: 4), kind: .day, start: 420, end: 1140),
         RosterShift(date: DayKey(year: 2026, month: 12, day: 5), kind: .day, start: 420, end: 1140),
         RosterShift(date: DayKey(year: 2026, month: 12, day: 6), kind: .night, start: 1140, end: 420),
         RosterShift(date: DayKey(year: 2026, month: 12, day: 30), kind: .day, start: 420, end: 1140)]
    }

    func testNextShiftWithItsSleepAndCaffeineTimes() throws {
        let calendar = try chicago()
        // 20:00 on Dec 5: today's day shift has started, tomorrow's night has not.
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 20)))
        let data = NextShiftWidgetData.make(roster: roster(), commute: 30, hasAccess: true, now: now, calendar: calendar)
        // Yesterday's and today's started shifts are left out, and Dec 30 is past the 14-day strip.
        XCTAssertEqual(data.shifts.count, 1)
        let next = try XCTUnwrap(data.next(at: now))
        XCTAssertEqual(next.kind, .night)
        func parts(_ date: Date) -> DateComponents { calendar.dateComponents([.day, .hour, .minute], from: date) }
        // Night 19:00 to 07:00, 30 min commute: sleep 08:00 to 15:00 on Dec 7, last caffeine 02:00.
        XCTAssertEqual(parts(next.start), DateComponents(day: 6, hour: 19, minute: 0))
        XCTAssertEqual(parts(next.sleepStart), DateComponents(day: 7, hour: 8, minute: 0))
        XCTAssertEqual(parts(next.sleepEnd), DateComponents(day: 7, hour: 15, minute: 0))
        XCTAssertEqual(parts(next.lastCaffeine), DateComponents(day: 7, hour: 2, minute: 0))
        // The timeline reloads 6 hours on (before the shift starts), then at the start.
        XCTAssertEqual(data.reloadDate(after: now), now.addingTimeInterval(6 * 3600))
        let late = next.start.addingTimeInterval(-3600)
        XCTAssertEqual(data.reloadDate(after: late), next.start)
        // Once it has started there is nothing next in the file.
        XCTAssertNil(data.next(at: next.start))
    }

    func testNoAccessOrNoShiftsShowsAddYourShifts() throws {
        let calendar = try chicago()
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 20)))
        let locked = NextShiftWidgetData.make(roster: roster(), commute: 30, hasAccess: false, now: now, calendar: calendar)
        XCTAssertEqual(locked, NextShiftWidgetData(hasAccess: false, shifts: []))
        XCTAssertNil(locked.next(at: now))
        let empty = NextShiftWidgetData.make(roster: [], commute: 30, hasAccess: true, now: now, calendar: calendar)
        XCTAssertTrue(empty.shifts.isEmpty)
        XCTAssertEqual(empty.reloadDate(after: now), now.addingTimeInterval(6 * 3600))
        // A file that says no access shows nothing even if it holds shifts.
        let start = now.addingTimeInterval(3600)
        let stale = NextShiftWidgetData(hasAccess: false, shifts: [NextShiftWidgetShift(
            kind: .day, start: start, sleepStart: start, sleepEnd: start, lastCaffeine: start)])
        XCTAssertNil(stale.next(at: now))
    }

    func testFileRoundTripsWithTheKeysTheWidgetReads() throws {
        let calendar = try chicago()
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 20)))
        let data = NextShiftWidgetData.make(roster: roster(), commute: 30, hasAccess: true, now: now, calendar: calendar)
        let encoded = try data.encoded()
        XCTAssertEqual(try NextShiftWidgetData.decoded(encoded), data)
        // Widget/NextShiftWidgetFile.swift decodes exactly these keys, with ISO 8601 dates.
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        XCTAssertEqual(Set(json.keys), ["version", "hasAccess", "shifts"])
        XCTAssertEqual(json["version"] as? Int, 1)
        let shift = try XCTUnwrap((json["shifts"] as? [[String: Any]])?.first)
        XCTAssertEqual(Set(shift.keys), ["kind", "start", "sleepStart", "sleepEnd", "lastCaffeine"])
        XCTAssertEqual(shift["kind"] as? String, "night")
        XCTAssertEqual(shift["start"] as? String, "2026-12-07T01:00:00Z")
    }

    func testWordingMatchesAndroid() {
        let text = NextShiftWidgetText.next(kind: .night, weekdayShort: "Tue", weekdayLong: "Tuesday", start: "7:00 PM",
                                            sleepStart: "8:00 AM", sleepEnd: "3:00 PM", lastCaffeine: "2:00 AM")
        XCTAssertEqual(text.title, "Next shift")
        XCTAssertEqual(text.headline, "Night, Tue 7:00 PM")
        XCTAssertEqual(text.lines, ["Sleep 8:00 AM to 3:00 PM", "Last caffeine 2:00 AM"])
        XCTAssertEqual(text.accessibilityLabel,
                       "Next shift: Night, Tuesday 7:00 PM. Sleep 8:00 AM to 3:00 PM. Last caffeine 2:00 AM.")
        XCTAssertEqual(NextShiftWidgetText.addShifts.headline, "Add your shifts")
        XCTAssertEqual(NextShiftWidgetText.addShifts.lines, ["Plan sleep around every shift."])
        for line in [text.headline, text.accessibilityLabel] + text.lines + NextShiftWidgetText.addShifts.lines {
            XCTAssertFalse(line.contains("\u{2014}"))
        }
        XCTAssertEqual(NextShiftWidgetData.sleepURL, "shiftbloom://sleep")
        XCTAssertEqual(NextShiftWidgetData.appGroup, "group.com.burnoutguard.nurse")
    }
}
