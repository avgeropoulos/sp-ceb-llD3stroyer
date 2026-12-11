import XCTest
@testable import BurnoutGuardCore

/// Shiftbloom's first-week fixes (docs/SHIFTBLOOM-FIRST-WEEK.md): roster-aware timing, the check-in's
/// shift length, the Outlook heads-up, the snapshot and paywall sentences and the new wording.
final class FirstWeekTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Chicago")!
        return c
    }

    /// December 5, 2026 at `hour`:`minute`, or that many days later.
    private func at(_ hour: Int, _ minute: Int = 0, day: Int = 5) throws -> Date {
        try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)))
    }

    private func parts(_ date: Date?) -> DateComponents? {
        date.map { calendar.dateComponents([.day, .hour, .minute], from: $0) }
    }

    private func schedule(_ shifts: [ScheduledShift]) -> ShiftScheduleResult {
        ShiftSchedule.schedule(shifts)
    }

    // MARK: - A.4 The reminder after the first check-in

    func testReminderTimeRoundsToFifteenMinutes() {
        XCTAssertEqual(FirstWeek.roundedReminderMinute(7 * 60), 7 * 60)
        XCTAssertEqual(FirstWeek.roundedReminderMinute(7 * 60 + 7), 7 * 60)
        XCTAssertEqual(FirstWeek.roundedReminderMinute(7 * 60 + 8), 7 * 60 + 15)
        XCTAssertEqual(FirstWeek.roundedReminderMinute(7 * 60 + 53), 8 * 60)
        XCTAssertEqual(FirstWeek.roundedReminderMinute(23 * 60 + 53), 0)
        XCTAssertEqual(FirstWeek.reminderTitle, "Same time tomorrow?")
        XCTAssertEqual(FirstWeek.reminderLine(time: "7:30 AM"), "A gentle reminder at 7:30 AM, or pick another time.")
        XCTAssertEqual(FirstWeek.reminderAccept, "Remind me")
        XCTAssertEqual(FirstWeek.reminderDecline, "Not now")
    }

    // MARK: - B.5 The break reminder

    func testBreakReminderWithoutARoster() throws {
        XCTAssertNil(FirstWeek.breakReminderDate(schedule([]), now: try at(9), calendar: calendar))
        XCTAssertEqual(FirstWeek.breakButton(hasShift: false), "Remind me in 4 hours")
        XCTAssertEqual(FirstWeek.breakButton(hasShift: true), "Remind me 4 hours into my next shift")
    }

    func testBreakReminderAimsAtTheNextShift() throws {
        let tomorrow = schedule([ScheduledShift(day: 1, kind: .day, start: 7 * 60, end: 19 * 60)])
        XCTAssertEqual(parts(FirstWeek.breakReminderDate(tomorrow, now: try at(20), calendar: calendar)),
                       DateComponents(day: 6, hour: 11, minute: 0))
    }

    func testBreakReminderDuringAShift() throws {
        let today = schedule([ScheduledShift(day: 0, kind: .day, start: 7 * 60, end: 19 * 60),
                              ScheduledShift(day: 1, kind: .day, start: 7 * 60, end: 19 * 60)])
        // Early in the shift: 4 hours after it started.
        XCTAssertEqual(parts(FirstWeek.breakReminderDate(today, now: try at(9), calendar: calendar)),
                       DateComponents(day: 5, hour: 11, minute: 0))
        // The 4-hour mark has passed: 4 hours from now.
        XCTAssertEqual(parts(FirstWeek.breakReminderDate(today, now: try at(12, 30), calendar: calendar)),
                       DateComponents(day: 5, hour: 16, minute: 30))
        // Yesterday's night shift, still running.
        let night = schedule([ScheduledShift(day: -1, kind: .night, start: 19 * 60, end: 7 * 60)])
        XCTAssertNotNil(FirstWeek.shiftInProgress(night, now: try at(3), calendar: calendar))
        XCTAssertEqual(parts(FirstWeek.breakReminderDate(night, now: try at(3), calendar: calendar)),
                       DateComponents(day: 5, hour: 7, minute: 0))
        XCTAssertNil(FirstWeek.shiftInProgress(night, now: try at(8), calendar: calendar))
    }

    // MARK: - B.6 Evening reminders

    func testEveningReminderKeepsItsTimeWhenFree() throws {
        let free = schedule([])
        XCTAssertEqual(parts(FirstWeek.eveningReminderDate(minute: 19 * 60, day: 0, result: free, today: try at(9),
                                                           calendar: calendar)),
                       DateComponents(day: 5, hour: 19, minute: 0))
        let dayShift = schedule([ScheduledShift(day: 0, kind: .day, start: 7 * 60, end: 19 * 60)])
        // The shift ends at 19:00, so 19:00 is free.
        XCTAssertEqual(parts(FirstWeek.eveningReminderDate(minute: 19 * 60, day: 0, result: dayShift, today: try at(9),
                                                           calendar: calendar)),
                       DateComponents(day: 5, hour: 19, minute: 0))
    }

    func testEveningReminderMovesAfterTheShiftOrSleep() throws {
        // A day shift to 19:30: an hour after it ends.
        let late = schedule([ScheduledShift(day: 0, kind: .day, start: 7 * 60, end: 19 * 60 + 30)])
        XCTAssertEqual(parts(FirstWeek.eveningReminderDate(minute: 19 * 60, day: 0, result: late, today: try at(9),
                                                           calendar: calendar)),
                       DateComponents(day: 5, hour: 20, minute: 30))
        // Yesterday's night shift: sleep 8:00 to 15:00 today, so a 14:00 reminder moves to 16:00.
        let night = schedule([ScheduledShift(day: -1, kind: .night, start: 19 * 60, end: 7 * 60)])
        XCTAssertEqual(parts(FirstWeek.eveningReminderDate(minute: 14 * 60, day: 0, result: night, today: try at(9),
                                                           calendar: calendar)),
                       DateComponents(day: 5, hour: 16, minute: 0))
    }

    func testEveningReminderSkipsTheDay() throws {
        // A night shift tonight: its sleep ends tomorrow.
        let night = schedule([ScheduledShift(day: 0, kind: .night, start: 19 * 60, end: 7 * 60)])
        XCTAssertNil(FirstWeek.eveningReminderDate(minute: 19 * 60, day: 0, result: night, today: try at(9), calendar: calendar))
        // An evening shift and its sleep run past midnight.
        let evening = schedule([ScheduledShift(day: 0, kind: .evening, start: 15 * 60, end: 23 * 60)])
        XCTAssertNil(FirstWeek.eveningReminderDate(minute: 19 * 60, day: 0, result: evening, today: try at(9), calendar: calendar))
        // Moved to 23:30, which is not before 23:00.
        let long = schedule([ScheduledShift(day: 0, kind: .day, start: 10 * 60, end: 22 * 60 + 30)])
        XCTAssertNil(FirstWeek.eveningReminderDate(minute: 19 * 60, day: 0, result: long, today: try at(9), calendar: calendar))
        // Tomorrow's 7:00 day shift: sleep from 22:30 tonight.
        let early = schedule([ScheduledShift(day: 1, kind: .day, start: 7 * 60, end: 19 * 60)])
        XCTAssertNil(FirstWeek.eveningReminderDate(minute: 22 * 60 + 45, day: 0, result: early, today: try at(9), calendar: calendar))
        XCTAssertEqual(parts(FirstWeek.eveningReminderDate(minute: 21 * 60, day: 0, result: early, today: try at(9),
                                                           calendar: calendar)),
                       DateComponents(day: 5, hour: 21, minute: 0))
    }

    func testGoodThingsReminderDatesOverTheRoster() throws {
        let now = try at(9)
        let free = FirstWeek.goodThingsReminderDates(minute: 21 * 60, result: schedule([]), now: now, calendar: calendar)
        XCTAssertEqual(free.count, 7)
        XCTAssertEqual(parts(free.first), DateComponents(day: 5, hour: 21, minute: 0))
        XCTAssertFalse(FirstWeek.rosterMovesReminder(minute: 21 * 60, result: schedule([]), now: now, calendar: calendar))

        let nights = schedule([ScheduledShift(day: 2, kind: .night, start: 19 * 60, end: 7 * 60)])
        let dates = FirstWeek.goodThingsReminderDates(minute: 21 * 60, result: nights, now: now, calendar: calendar)
        XCTAssertEqual(dates.count, 6)
        XCTAssertFalse(dates.contains { calendar.component(.day, from: $0) == 7 })
        XCTAssertTrue(FirstWeek.rosterMovesReminder(minute: 21 * 60, result: nights, now: now, calendar: calendar))

        // Already past today: from tomorrow.
        let late = FirstWeek.goodThingsReminderDates(minute: 8 * 60, result: schedule([]), now: now, calendar: calendar)
        XCTAssertEqual(late.count, 6)
        XCTAssertEqual(parts(late.first), DateComponents(day: 6, hour: 8, minute: 0))
    }

    func testPendingNotificationsStayUnderTheIOSLimit() {
        XCTAssertEqual(NotificationBudget.myShifts, 30)
        XCTAssertEqual(NotificationBudget.credentials, 12)
        XCTAssertEqual(NurseTools.maxCredentialReminders, 12)
        XCTAssertEqual(NotificationBudget.goodThingsOneOffs, 7)
        XCTAssertEqual(FirstWeek.reminderDays, 7)
        XCTAssertEqual(NotificationBudget.checkInOneOffs, 5)
        XCTAssertEqual(NotificationBudget.worstCase, 30 + 12 + 7 + 5 + 8)
        XCTAssertLessThan(NotificationBudget.worstCase, NotificationBudget.iOSLimit)
    }

    // MARK: - B.7 The check-in's shift length

    func testLengthBandFromRosterTimes() {
        XCTAssertEqual(FirstWeek.lengthBand(minutes: 8 * 60), .upTo8)
        XCTAssertEqual(FirstWeek.lengthBand(minutes: 8 * 60 + 30), .upTo8)
        XCTAssertEqual(FirstWeek.lengthBand(minutes: 9 * 60), .about10)
        XCTAssertEqual(FirstWeek.lengthBand(minutes: 10 * 60), .about10)
        XCTAssertEqual(FirstWeek.lengthBand(minutes: 11 * 60), .twelvePlus)
        XCTAssertEqual(FirstWeek.lengthBand(minutes: 12 * 60 + 30), .twelvePlus)

        let today = DayKey(year: 2026, month: 12, day: 5)
        let yesterday = today.adding(days: -1)
        XCTAssertNil(FirstWeek.checkInLength([], today: today))
        XCTAssertEqual(FirstWeek.checkInLength([RosterShift(date: yesterday, kind: .day, start: 7 * 60, end: 15 * 60)],
                                               today: today), .upTo8)
        XCTAssertEqual(FirstWeek.checkInLength([RosterShift(date: yesterday, kind: .day, start: 7 * 60, end: 17 * 60)],
                                               today: today), .about10)
        XCTAssertEqual(FirstWeek.checkInLength([RosterShift(date: yesterday, kind: .night, start: 19 * 60, end: 7 * 60 + 30)],
                                               today: today), .twelvePlus)
        XCTAssertNil(FirstWeek.checkInLength([RosterShift(date: today, kind: .day, start: 7 * 60, end: 19 * 60)], today: today))
    }

    // MARK: - E.18 Outlook heads-up

    func testOutlookHeadsUp() {
        XCTAssertNil(FirstWeek.outlookHeadsUp(schedule([])))
        let run = schedule((1...3).map { ScheduledShift(day: $0, kind: .night, start: 19 * 60, end: 7 * 60) })
        XCTAssertEqual(FirstWeek.outlookHeadsUp(run),
                       "Heads-up: your shifts include 3 nights in a row. This outlook is based on your check-ins only.")
        let quick = schedule([ScheduledShift(day: 0, kind: .evening, start: 15 * 60, end: 23 * 60),
                              ScheduledShift(day: 1, kind: .day, start: 7 * 60, end: 19 * 60)])
        XCTAssertEqual(FirstWeek.outlookHeadsUp(quick),
                       "Heads-up: your shifts include a short gap between shifts. This outlook is based on your check-ins only.")
        // Past the next 7 days: no line.
        let later = schedule((8...10).map { ScheduledShift(day: $0, kind: .night, start: 19 * 60, end: 7 * 60) })
        XCTAssertNil(FirstWeek.outlookHeadsUp(later))
    }

    // MARK: - D.14 The plan after paying

    func testPaywallSentenceNamesThePracticeDays() {
        // SB-02: one plan everywhere; the snapshot's separate 5-day plan is gone.
        XCTAssertEqual(NurseSnapshot.plan, NurseMapPlanChoice.standard)
        XCTAssertEqual(NurseMap.practiceLine(NurseSnapshot.plan), "Your plan: practicing 3 days a week.")
        XCTAssertEqual(NurseMap.practiceLine(NurseMapPlanChoice(daysPerWeek: 1, changes: [])), "Your plan: practicing 1 day a week.")
        XCTAssertEqual(NurseSnapshot.planToSave(hasSavedPlan: false, hasMapResult: true), .standard)
        XCTAssertNil(NurseSnapshot.planToSave(hasSavedPlan: true, hasMapResult: true))
        XCTAssertNil(NurseSnapshot.planToSave(hasSavedPlan: false, hasMapResult: false))
    }

    // MARK: - Wording

    func testDayScoreAndOtherWording() {
        XCTAssertEqual(FirstWeek.dayStrain, "Day strain")
        XCTAssertEqual(FirstWeek.dayStrainExplanation,
                       "Day strain is a 0 to 100 summary of your own check-ins. Higher means a tougher day, lower means a lighter one. It is a wellness summary, not a medical measure.")
        XCTAssertEqual(FirstWeek.weekAverage(41, previous: 44), "Average day strain: 41, down 3 from the week before (lighter)")
        XCTAssertEqual(FirstWeek.weekAverage(44, previous: 41), "Average day strain: 44, up 3 from the week before (tougher)")
        XCTAssertEqual(FirstWeek.weekAverage(41, previous: 42), "Average day strain: 41, about the same as the week before")
        XCTAssertEqual(FirstWeek.weekAverage(41, previous: nil), "Average day strain: 41")
        XCTAssertEqual(FirstWeek.whatIfAverage(41), "Your average day strain over your last 30 days of check-ins: 41.")
        XCTAssertEqual(FirstWeek.outlookBuilding, "Your day strain may be building")
        XCTAssertEqual(MonthRecap.dayStrainLabel, "Average day strain")
        XCTAssertEqual(MonthRecap.strainValue(41, change: -3), "41, down 3 from last month (lighter)")
        XCTAssertEqual(MonthRecap.strainValue(41, change: 3), "41, up 3 from last month (tougher)")
        XCTAssertEqual(MonthRecap.strainValue(41, change: 1), "41, about the same as last month")
        XCTAssertEqual(FirstWeek.oneMinuteLink, "Reset for 1 minute")
        XCTAssertEqual(MonthRecap.mapLabel, "Burnout map score")
        XCTAssertEqual(MonthRecap.shiftsValue(shifts: 1, nights: 1, long: 0), "1 shift: 1 night, 0 of them 12 hours or longer")
        XCTAssertEqual(MonthRecap.shiftsValue(shifts: 12, nights: 4, long: 3), "12 shifts: 4 nights, 3 of them 12 hours or longer")
        XCTAssertEqual(ShiftSchedule.emptyLine, "Add your next shifts, or import them from your calendar in one tap.")
        XCTAssertEqual(MilestoneID.streak7.badge, "7 check-ins in a row")
        XCTAssertEqual(ShiftbloomGrowth.cardLevelLine(4), "Stage 4")
        XCTAssertEqual(FirstWeek.paywallHardShift, "Had a hard shift? Take a moment (free)")
        XCTAssertEqual(FirstWeek.checkInDescription,
                       "A few quick questions about how you slept, how you feel and yesterday's shift.")

        let texts: [String] = [
            FirstWeek.paywallHardShift, FirstWeek.founderStoryTitle, FirstWeek.reminderTitle,
            FirstWeek.reminderLine(time: "7:30 AM"), FirstWeek.breakButtonPlain, FirstWeek.breakButtonRoster,
            FirstWeek.dayStrain, FirstWeek.dayStrainExplanation, FirstWeek.averageDayStrain, FirstWeek.outlookBuilding,
            FirstWeek.whatIfLine, FirstWeek.outlookInput, FirstWeek.oneMinuteLink, FirstWeek.checkInDescription,
            FirstWeek.headsUpLine("3 nights in a row"), FirstWeek.pickUpRow, FirstWeek.widgetTip,
            NurseProgress.levelLine(.empty()), NurseProgress.plantLabel(name: "Seed", level: 1),
            NurseSnapshot.percentileSentence(30), NurseSnapshot.percentileSentence(70)
        ]
        for text in texts {
            XCTAssertFalse(text.contains("\u{2014}"), text)
            XCTAssertFalse(text.isEmpty)
        }
    }
}
