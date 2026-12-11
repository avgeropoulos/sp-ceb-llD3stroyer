import XCTest
@testable import BurnoutGuardCore

/// Shiftbloom's trust release (docs/SHIFTBLOOM-TRUST.md): the always-free list, the access state and the
/// screen the app opens on, the roster state and quiet reminders, the trial end date and the paywall's
/// words, Time off, and the small copy pieces. The roster cases are the same table as Android's
/// ShiftbloomTrustTest.kt.
final class ShiftbloomTrustTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Chicago")!
        return c
    }

    private let us = Locale(identifier: "en_US")

    /// December 5, 2026 at `hour`:`minute`, or another day of December.
    private func at(_ hour: Int, _ minute: Int = 0, day: Int = 5) throws -> Date {
        try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)))
    }

    private func parts(_ date: Date?) -> DateComponents? {
        date.map { calendar.dateComponents([.day, .hour, .minute], from: $0) }
    }

    // MARK: - SB-01 Shared helpers

    func testJoinNames() {
        XCTAssertEqual(ShiftbloomTrust.joinNames(["Kubo et al., 2022"]), "Kubo et al., 2022")
        XCTAssertEqual(ShiftbloomTrust.joinNames(["Kubo et al., 2022", "Ruggiero, 2014"]), "Kubo et al., 2022 and Ruggiero, 2014")
        XCTAssertEqual(ShiftbloomTrust.joinNames(["A", "B", "C"]), "A, B and C")
        XCTAssertEqual(ShiftbloomTrust.sourcesRow(["Kubo et al., 2022"]), "Source: Kubo et al., 2022")
        XCTAssertEqual(ShiftbloomTrust.sourcesRow(["Kubo et al., 2022", "Ruggiero, 2014"]),
                       "Sources: Kubo et al., 2022 and Ruggiero, 2014")
    }

    func testCredentialSpellingMigratesOnce() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("migrate-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = CheckInStore(fileURL: url)
        let expires = DayKey(year: 2027, month: 6, day: 30)
        let british = "RN licen" + "ce"
        try store.saveCredential(Credential(id: "rn", name: british, expires: expires, ceHoursRequired: 30))
        try store.saveCredential(Credential(id: "lpn", name: "LPN/LVN licen" + "ce", expires: expires, ceHoursRequired: nil))
        try store.saveCredential(Credential(id: "own", name: "RN Licen" + "ce notes", expires: expires, ceHoursRequired: nil))
        XCTAssertTrue(try store.migrateCredentialSpelling())
        XCTAssertEqual(store.data.credentials.first { $0.id == "rn" }?.name, "RN license")
        XCTAssertEqual(store.data.credentials.first { $0.id == "lpn" }?.name, "LPN/LVN license")
        XCTAssertEqual(store.data.credentials.first { $0.id == "own" }?.name, "RN Licen" + "ce notes")
        // Once: nothing left to change.
        XCTAssertFalse(try store.migrateCredentialSpelling())
        XCTAssertEqual(ShiftbloomTrust.migratedCredentialName("RN license"), "RN license")
    }

    // MARK: - 0.1 The always-free list

    func testAlwaysFreeListAndLine() {
        XCTAssertEqual(ShiftbloomFree.features.map(\.rawValue),
                       ["checkIn", "hardShift", "goodThings", "roster", "licenses", "history", "settings", "exportDelete"])
        XCTAssertEqual(ShiftbloomFree.alwaysFreeLine,
                       "Always free in Shiftbloom: the daily check-in, After a hard shift, Three good things, your roster, your license list, your history, Settings, and export and delete.")
        XCTAssertEqual(YourShiftbloomCopy.rows, ["Today's check-in", "After a hard shift", "Three good things", "My shifts",
                                                  "My license and certifications", "Your history", "Settings",
                                                  "Export my data", "Delete all my data"])
        XCTAssertEqual(ShiftbloomFree.features.filter(\.readOnly), [.roster, .licenses, .history])
    }

    // MARK: - 0.2 Access state

    func testAccessStateTruthTable() throws {
        let now = try at(12)
        func resolve(_ e: Bool?, trial: Bool = false, ever: Bool = false, wasTrial: Bool = false,
                     hoursAgo: Double? = nil, bypass: Bool = false) -> AccessState {
            AccessState.resolve(entitlement: e, inTrial: trial, everHadAccess: ever, lastAccessWasTrial: wasTrial,
                                lastConfirmedAt: hoursAgo.map { now.addingTimeInterval(-$0 * 3600) }, now: now,
                                debugBypass: bypass)
        }
        XCTAssertEqual(resolve(true, ever: true, hoursAgo: 0), .active)
        XCTAssertEqual(resolve(true, trial: true, ever: true, wasTrial: true, hoursAgo: 0), .trial)
        XCTAssertEqual(resolve(false, ever: true, wasTrial: true, hoursAgo: 200), .trialEnded)
        XCTAssertEqual(resolve(false, ever: true, wasTrial: false, hoursAgo: 200), .lapsed)
        XCTAssertEqual(resolve(false), .neverSubscribed)
        XCTAssertEqual(resolve(nil, ever: true, hoursAgo: 10), .active)
        XCTAssertEqual(resolve(nil, ever: true, hoursAgo: 72), .active)
        XCTAssertEqual(resolve(nil, ever: true, hoursAgo: 80), .offline)
        XCTAssertEqual(resolve(nil), .offline)
        XCTAssertEqual(resolve(false, bypass: true), .active)
        XCTAssertEqual(resolve(nil, bypass: true), .active)
    }

    func testStatusLines() {
        XCTAssertEqual(YourShiftbloomCopy.status(.trialEnded), "Your free trial has ended. Your data is still here, on this phone.")
        XCTAssertEqual(YourShiftbloomCopy.status(.lapsed), "Your subscription has ended. Your data is still here, on this phone.")
        XCTAssertEqual(YourShiftbloomCopy.status(.neverSubscribed), "Your data is here, on this phone. These stay free.")
        XCTAssertEqual(YourShiftbloomCopy.status(.offline),
                       "We couldn't check your subscription. Connect to the internet and tap Try again. Everything below still works.")
        XCTAssertNil(YourShiftbloomCopy.status(.active))
        XCTAssertNil(YourShiftbloomCopy.status(.trial))
    }

    // MARK: - SB-04 The screen the app opens on

    private func route(_ access: AccessState, freeLook: Bool = false, showsSnapshot: Bool = false,
                       stage: String? = nil, hasCheckIns: Bool = true, isNurse: Bool = true) -> RootRoute {
        RootRoute.resolve(hasOnboarded: true, isLoading: false, access: access, freeLook: freeLook,
                          showsSnapshot: showsSnapshot, snapshotStage: stage, hasCheckIns: hasCheckIns, isNurse: isNurse)
    }

    func testRootRouteForEachState() {
        XCTAssertEqual(route(.trialEnded), .yourShiftbloom)
        XCTAssertEqual(route(.lapsed), .yourShiftbloom)
        XCTAssertEqual(route(.neverSubscribed), .yourShiftbloom)
        XCTAssertEqual(route(.offline), .yourShiftbloom)
        XCTAssertEqual(route(.active), .main)
        XCTAssertEqual(route(.trial), .main)
    }

    func testRootRouteNeverLocksOutWithoutCheckIns() {
        for access in [AccessState.trialEnded, .lapsed, .offline] {
            XCTAssertEqual(route(access, hasCheckIns: false), .yourShiftbloom, "\(access)")
            XCTAssertEqual(route(access, showsSnapshot: true, hasCheckIns: false), .yourShiftbloom, "\(access)")
            XCTAssertEqual(route(access, stage: "plan", hasCheckIns: false), .yourShiftbloom, "\(access)")
            XCTAssertEqual(route(access, stage: "skipped", hasCheckIns: false), .yourShiftbloom, "\(access)")
        }
        // Only the never-subscribed nurse waits for the first check-in.
        XCTAssertEqual(route(.neverSubscribed, hasCheckIns: false), .firstCheckIn)
    }

    func testRootRouteBranchOrder() {
        XCTAssertEqual(RootRoute.resolve(hasOnboarded: false, isLoading: true, access: .active, freeLook: false,
                                         showsSnapshot: false, snapshotStage: nil, hasCheckIns: false), .onboarding)
        XCTAssertEqual(RootRoute.resolve(hasOnboarded: true, isLoading: true, access: .active, freeLook: false,
                                         showsSnapshot: false, snapshotStage: nil, hasCheckIns: false), .loading)
        // The new user's flow is unchanged: snapshot, then the plan paywall, then the first check-in.
        XCTAssertEqual(route(.neverSubscribed, freeLook: true), .freeLook)
        XCTAssertEqual(route(.neverSubscribed, showsSnapshot: true, hasCheckIns: false), .snapshot)
        XCTAssertEqual(route(.neverSubscribed, stage: "plan", hasCheckIns: false), .planPaywall)
        XCTAssertEqual(route(.neverSubscribed, stage: "skipped", hasCheckIns: false), .firstCheckIn)
        // After the first check-in: the home, never the bare paywall.
        XCTAssertEqual(route(.neverSubscribed, stage: "skipped"), .yourShiftbloom)
        // Burnout Guard keeps its bare paywall.
        XCTAssertEqual(route(.neverSubscribed, isNurse: false), .paywall)
        XCTAssertEqual(route(.neverSubscribed, hasCheckIns: false, isNurse: false), .firstCheckIn)
    }

    // MARK: - 0.3 Roster state and 0.4 quiet reminders (shared table with Android)

    /// Night shift 19:00 to 07:00 on Dec 5, sleep 08:00 to 15:00 on Dec 6.
    private var night: ShiftScheduleResult {
        ShiftSchedule.schedule([ScheduledShift(day: 0, kind: .night, start: 19 * 60, end: 7 * 60)])
    }

    /// A day shift 07:00 to 19:00 on Dec 5, its sleep the night before (22:30 to 05:30).
    private var dayShift: ShiftScheduleResult {
        ShiftSchedule.schedule([ScheduledShift(day: 0, kind: .day, start: 7 * 60, end: 19 * 60)])
    }

    private func assertStateMatchesBusyStretches(_ result: ShiftScheduleResult, _ now: Date,
                                                 file: StaticString = #filePath, line: UInt = #line) {
        let covered = FirstWeek.busyStretches(result, today: now, calendar: calendar).contains { $0.start <= now && now < $0.end }
        let state = RosterState.at(result: result, now: now, calendar: calendar)
        XCTAssertEqual(state != .off, covered, "\(state)", file: file, line: line)
    }

    func testNightShiftStates() throws {
        let s22 = try at(22)
        XCTAssertEqual(RosterState.at(result: night, now: s22, calendar: calendar), .working)
        assertStateMatchesBusyStretches(night, s22)
        // 10:00 the next day: in the planned sleep. The roster as seen from that day has the shift as yesterday's.
        let next10 = try at(10, day: 6)
        let fromNextDay = ShiftSchedule.schedule([ScheduledShift(day: -1, kind: .night, start: 19 * 60, end: 7 * 60)])
        XCTAssertEqual(RosterState.at(result: fromNextDay, now: next10, calendar: calendar), .sleeping)
        assertStateMatchesBusyStretches(fromNextDay, next10)
        let next1630 = try at(16, 30, day: 6)
        XCTAssertEqual(RosterState.at(result: fromNextDay, now: next1630, calendar: calendar), .off)
        assertStateMatchesBusyStretches(fromNextDay, next1630)
        // A 13:00 check-in reminder on that day moves to 16:00 (1 hour after sleep ends).
        XCTAssertEqual(parts(QuietReminders.fireDate(minute: 13 * 60, day: 0, result: fromNextDay, today: try at(9, day: 6),
                                                     calendar: calendar)),
                       DateComponents(day: 6, hour: 16, minute: 0))
    }

    func testDayShiftStates() throws {
        let noon = try at(12)
        XCTAssertEqual(RosterState.at(result: dayShift, now: noon, calendar: calendar), .working)
        assertStateMatchesBusyStretches(dayShift, noon)
        // The stretch of a 07:00 to 19:00 day shift ends at 19:00, so a 19:00 streak reminder keeps its time
        // (the evening rule); the next case shows the move and the skip.
        let fire = QuietReminders.fireDate(minute: 19 * 60, day: 0, result: dayShift, today: try at(9), calendar: calendar)
        XCTAssertEqual(fire, FirstWeek.eveningReminderDate(minute: 19 * 60, day: 0, result: dayShift, today: try at(9),
                                                           calendar: calendar))
        XCTAssertEqual(parts(fire), DateComponents(day: 5, hour: 19, minute: 0))
        let late = ShiftSchedule.schedule([ScheduledShift(day: 0, kind: .day, start: 7 * 60, end: 19 * 60 + 30)])
        XCTAssertEqual(parts(QuietReminders.fireDate(minute: 19 * 60, day: 0, result: late, today: try at(9), calendar: calendar)),
                       DateComponents(day: 5, hour: 20, minute: 30))
        XCTAssertEqual(RosterState.at(result: late, now: try at(19, 15), calendar: calendar), .working)
        // The night before the shift is its planned sleep.
        let earlyMorning = try at(3)
        XCTAssertEqual(RosterState.at(result: dayShift, now: earlyMorning, calendar: calendar), .sleeping)
        assertStateMatchesBusyStretches(dayShift, earlyMorning)
    }

    func testStretchEndingLateSkips() throws {
        // A shift to 22:30: a 19:00 reminder would move to 23:30, past 23:00, so it skips.
        let long = ShiftSchedule.schedule([ScheduledShift(day: 0, kind: .day, start: 10 * 60, end: 22 * 60 + 30)])
        XCTAssertNil(QuietReminders.fireDate(minute: 19 * 60, day: 0, result: long, today: try at(9), calendar: calendar))
        let s19 = try at(19)
        XCTAssertEqual(RosterState.at(result: long, now: s19, calendar: calendar), .working)
        assertStateMatchesBusyStretches(long, s19)
    }

    func testNoRosterIsOffAndUnchanged() throws {
        let none = ShiftSchedule.schedule([])
        for hour in [0, 7, 13, 19, 23] {
            let now = try at(hour)
            XCTAssertEqual(RosterState.at(result: none, now: now, calendar: calendar), .off)
            assertStateMatchesBusyStretches(none, now)
        }
        XCTAssertEqual(parts(QuietReminders.fireDate(minute: 7 * 60 + 30, day: 1, result: none, today: try at(9), calendar: calendar)),
                       DateComponents(day: 6, hour: 7, minute: 30))
        XCTAssertFalse(QuietReminders.rosterMoves(minute: 7 * 60 + 30, result: none, now: try at(9), days: 5, calendar: calendar))
    }

    func testEssentialReminderFiresInsideSleep() throws {
        // A license reminder at 09:00 the day after a night shift, inside the sleep window: essential, so it
        // is never moved. Only non-urgent kinds go through QuietReminders.
        let fromNextDay = ShiftSchedule.schedule([ScheduledShift(day: -1, kind: .night, start: 19 * 60, end: 7 * 60)])
        XCTAssertEqual(RosterState.at(result: fromNextDay, now: try at(9, day: 6), calendar: calendar), .sleeping)
        XCTAssertTrue(ReminderClass.essential.firesOnTimeOff)
        XCTAssertFalse(ReminderClass.userTimed.firesOnTimeOff)
        XCTAssertFalse(ReminderClass.nonUrgent.firesOnTimeOff)
    }

    func testMorningOneOffsStayInBudget() throws {
        let now = try at(5)
        let nights = ShiftSchedule.schedule([ScheduledShift(day: 0, kind: .night, start: 19 * 60, end: 7 * 60),
                                             ScheduledShift(day: 1, kind: .night, start: 19 * 60, end: 7 * 60)])
        let minute = 7 * 60 + 30
        XCTAssertTrue(QuietReminders.rosterMoves(minute: minute, result: nights, now: now, days: QuietReminders.checkInDays,
                                                 calendar: calendar))
        let dates = QuietReminders.dates(minute: minute, result: nights, now: now, days: QuietReminders.checkInDays,
                                         calendar: calendar)
        XCTAssertLessThanOrEqual(dates.count, NotificationBudget.checkInOneOffs)
        XCTAssertEqual(QuietReminders.checkInDays, NotificationBudget.checkInOneOffs)
        // None fires while working or in a planned sleep window. The stretches are placed once, from `now`, so
        // each date is checked against the real roster and not one shifted to start on that date.
        let busy = FirstWeek.busyStretches(nights, today: now, calendar: calendar)
        XCTAssertEqual(busy.count, 2)
        for d in dates {
            XCTAssertFalse(busy.contains { $0.start <= d && d < $0.end }, "\(d)")
        }
        XCTAssertLessThan(NotificationBudget.worstCase, NotificationBudget.iOSLimit)
    }

    func testTimeOffQuietsNonUrgentDays() throws {
        let now = try at(5)
        let none = ShiftSchedule.schedule([])
        let off = [TimeOffRange(start: DayKey(year: 2026, month: 12, day: 6), end: DayKey(year: 2026, month: 12, day: 7))]
        let dates = QuietReminders.dates(minute: 7 * 60 + 30, result: none, now: now, days: 5, timeOff: off, calendar: calendar)
        XCTAssertEqual(dates.map { calendar.component(.day, from: $0) }, [5, 8, 9])
        XCTAssertTrue(QuietReminders.rosterMoves(minute: 7 * 60 + 30, result: none, now: now, days: 5, timeOff: off,
                                                 calendar: calendar))
        // Time off 6 days ahead (Dec 11) replaces the repeat too, while only 5 one-offs are planned.
        let later = [TimeOffRange(start: DayKey(year: 2026, month: 12, day: 11), end: DayKey(year: 2026, month: 12, day: 12))]
        XCTAssertFalse(QuietReminders.rosterMoves(minute: 7 * 60 + 30, result: none, now: now, days: 5, timeOff: later,
                                                  calendar: calendar))
        XCTAssertTrue(QuietReminders.rosterMoves(minute: 7 * 60 + 30, result: none, now: now, days: 5, timeOff: later,
                                                 timeOffDays: QuietReminders.timeOffDays, calendar: calendar))
        let ahead = [TimeOffRange(start: DayKey(year: 2026, month: 12, day: 12), end: DayKey(year: 2026, month: 12, day: 12))]
        XCTAssertFalse(QuietReminders.rosterMoves(minute: 7 * 60 + 30, result: none, now: now, days: 5, timeOff: ahead,
                                                  timeOffDays: QuietReminders.timeOffDays, calendar: calendar))
        XCTAssertEqual(QuietReminders.dates(minute: 7 * 60 + 30, result: none, now: now, days: QuietReminders.checkInDays,
                                            timeOff: later, calendar: calendar).count, 5)
    }

    func testWeeklyRecapOnTheNextSunday() throws {
        // Dec 5, 2026 is a Saturday: the next Sunday is Dec 6.
        let recap = try XCTUnwrap(QuietReminders.weeklyRecapDate(minute: 18 * 60, result: ShiftSchedule.schedule([]),
                                                                  now: try at(9), calendar: calendar))
        XCTAssertEqual(parts(recap.planned), DateComponents(day: 6, hour: 18, minute: 0))
        XCTAssertEqual(recap.fire, recap.planned)
        // A Sunday evening shift covers 18:00 and its sleep runs past 23:00, so the recap skips that Sunday.
        let evening = ShiftSchedule.schedule([ScheduledShift(day: 1, kind: .evening, start: 15 * 60, end: 23 * 60)])
        let moved = try XCTUnwrap(QuietReminders.weeklyRecapDate(minute: 18 * 60, result: evening, now: try at(9),
                                                                 calendar: calendar))
        XCTAssertNil(moved.fire)
    }

    // MARK: - SB-06a Words with the device's time

    func testGreetingAndTimeWords() {
        XCTAssertEqual(NurseLayout.nurseGreeting, "Hello")
        XCTAssertEqual(ReminderCopy.remindAt("12:30 PM"), "Remind me at 12:30 PM")
        XCTAssertEqual(ReminderCopy.reminderSet("12:30"), "Reminder set for 12:30.")
        XCTAssertEqual(ReminderCopy.reminderFailed("12:30 PM"),
                       "Couldn't set a reminder. It may be past 12:30 PM, or notifications are turned off.")
        XCTAssertEqual(ReminderCopy.weeklyRecapFooter("18:00"), "A note on Sundays at 18:00 to look back at your week in Trends.")
        XCTAssertEqual(ReminderCopy.licenseRemindersLine("9:00 AM"), "At 9:00 AM, 90, 30 and 7 days before.")
    }

    // MARK: - SB-03 The privacy promise

    func testPrivacyCopy() {
        XCTAssertEqual(ShiftbloomGrowth.privacyLine, "Your answers never leave this phone. No account. Your employer can't see them.")
        XCTAssertEqual(PrivacyCopy.settingsFooter,
                       "The app only downloads updated research content and checks for updates. Nothing you enter is sent.")
        XCTAssertEqual(PrivacyCopy.purchasesIOS, "Purchases go through the App Store.")
        XCTAssertEqual(PrivacyCopy.teamFooter, "Want this for your unit?")
        XCTAssertEqual(PrivacyCopy.teamEmail, "Email us")
        XCTAssertEqual(PrivacyCopy.teamFooterLine, "Want this for your unit? Email us.")
        XCTAssertEqual(PrivacyCopy.teamRow, "Bring Shiftbloom to your team")
    }

    // MARK: - SB-08 Trial end date and paywall words

    func testTrialEndDay() {
        let dec11 = DayKey(year: 2026, month: 12, day: 11)
        XCTAssertEqual(TrialOffer.endDay(start: dec11, unit: .day, value: 7), DayKey(year: 2026, month: 12, day: 18))
        XCTAssertEqual(TrialOffer.endDay(start: dec11, unit: .week, value: 1), DayKey(year: 2026, month: 12, day: 18))
        XCTAssertEqual(TrialOffer.endDay(start: dec11, unit: .day, value: 3), DayKey(year: 2026, month: 12, day: 14))
        XCTAssertEqual(TrialOffer.endDay(start: DayKey(year: 2027, month: 1, day: 31), unit: .month, value: 1),
                       DayKey(year: 2027, month: 2, day: 28))
        XCTAssertEqual(TrialOffer.endDay(start: DayKey(year: 2028, month: 1, day: 31), unit: .month, value: 1),
                       DayKey(year: 2028, month: 2, day: 29))
        XCTAssertEqual(TrialOffer.endDay(start: dec11, unit: .year, value: 1), DayKey(year: 2027, month: 12, day: 11))
        // The Swift side of "unparseable": no free phase gives nil.
        XCTAssertNil(TrialOffer.endDay(start: dec11, unit: .day, value: 0))
        XCTAssertEqual(TrialOffer.reminderDay(start: dec11, end: DayKey(year: 2026, month: 12, day: 18)),
                       DayKey(year: 2026, month: 12, day: 16))
        XCTAssertEqual(TrialOffer.days(start: dec11, unit: .week, value: 1), 7)
    }

    func testPaywallCopy() {
        XCTAssertEqual(PaywallCopy.terms(price: "$49.99", end: "Dec 18", period: .year, platform: .ios),
                       "Free until Dec 18. Then $49.99 a year, renewing until you cancel in your Apple ID settings. Cancel at least 24 hours before Dec 18 and you won't be charged.")
        XCTAssertEqual(PaywallCopy.terms(price: "$49.99", end: "Dec 18", period: .year, platform: .android),
                       "Free until Dec 18. Then $49.99 a year, renewing until you cancel in Google Play. Cancel at least a day before Dec 18 and you won't be charged.")
        XCTAssertEqual(PaywallCopy.terms(price: "$5.99", end: nil, period: .month, platform: .ios),
                       "$5.99 a month, renewing until you cancel in your Apple ID settings.")
        XCTAssertEqual(PaywallCopy.terms(price: "$49.99", end: nil, period: .year, platform: .android),
                       "$49.99 a year, renewing until you cancel in Google Play.")
        XCTAssertEqual(PaywallCopy.timelineToday, "Today: full access, free.")
        XCTAssertEqual(PaywallCopy.timelineReminder("Dec 16"), "Dec 16: we remind you the trial is ending.")
        XCTAssertEqual(PaywallCopy.timelineEnd("Dec 18", price: "$49.99", period: .year),
                       "Dec 18: your subscription starts at $49.99 a year unless you cancel before then.")
        XCTAssertEqual(PaywallCopy.trialTitle(days: 7), "Try Shiftbloom free for 7 days")
        XCTAssertEqual(PaywallCopy.benefits, ["Sleep planned around every shift", "Should I pick up this shift? Hours and pay",
                                              "License and CE reminders", "Your 12-week plan, a minute at a time"])
        XCTAssertEqual(PaywallCopy.loadingPrices, "Loading prices...")
        XCTAssertEqual(PaywallCopy.pricesFailed, "Prices couldn't be loaded. Check your connection and try again.")
        for p in [PaywallPlatform.ios, .android] {
            XCTAssertFalse(PaywallCopy.terms(price: "$1", end: "Dec 18", period: .year, platform: p).contains("cancelled"))
        }
    }

    func testPaywallDates() {
        let today = DayKey(year: 2026, month: 12, day: 11)
        XCTAssertEqual(ShiftbloomTrust.paywallDate(DayKey(year: 2026, month: 12, day: 18), today: today, locale: us, calendar: calendar),
                       "Dec 18")
        XCTAssertEqual(ShiftbloomTrust.paywallDate(DayKey(year: 2027, month: 1, day: 3), today: today, locale: us, calendar: calendar),
                       "Jan 3, 2027")
    }

    // MARK: - SB-10 Time off

    func testTimeOffLineAndRanges() {
        let today = DayKey(year: 2026, month: 12, day: 11)
        let range = TimeOffRange(start: DayKey(year: 2026, month: 12, day: 20), end: DayKey(year: 2027, month: 1, day: 10))
        XCTAssertEqual(TimeOffCopy.todayLine(range, today: today, locale: us, calendar: calendar),
                       "Time off from Dec 20 to Jan 10. Your streak is paused and reminders are quiet.")
        let far = TimeOffRange(start: DayKey(year: 2027, month: 12, day: 20), end: DayKey(year: 2028, month: 1, day: 10))
        XCTAssertEqual(TimeOffCopy.todayLine(far, today: today, locale: us, calendar: calendar),
                       "Time off from Dec 20, 2027 to Jan 10, 2028. Your streak is paused and reminders are quiet.")
        XCTAssertTrue(range.contains(DayKey(year: 2026, month: 12, day: 20)))
        XCTAssertTrue(range.contains(DayKey(year: 2027, month: 1, day: 10)))
        XCTAssertFalse(range.contains(DayKey(year: 2027, month: 1, day: 11)))
        // Ending early keeps the days already taken; a range that starts today goes.
        let midway = DayKey(year: 2026, month: 12, day: 25)
        XCTAssertEqual(TimeOffRange.ending(on: midway, in: [range]),
                       [TimeOffRange(start: range.start, end: DayKey(year: 2026, month: 12, day: 24))])
        XCTAssertEqual(TimeOffRange.ending(on: range.start, in: [range]), [])
        // Saving replaces an overlapping range and keeps the others.
        let past = TimeOffRange(start: DayKey(year: 2026, month: 11, day: 1), end: DayKey(year: 2026, month: 11, day: 3))
        let replaced = TimeOffRange.saving(TimeOffRange(start: midway, end: DayKey(year: 2027, month: 1, day: 2)), in: [past, range], today: today)
        XCTAssertEqual(replaced.count, 2)
        XCTAssertEqual(replaced.first, past)
        XCTAssertEqual(TimeOffCopy.footer, "Pause your streak and quiet reminders while you're away. License reminders stay on.")
        XCTAssertEqual(TimeOffCopy.simpleModeFooter, "Hide the plant, points and streak.")
        XCTAssertEqual(TimeOffCopy.simpleOffer, "Prefer it simpler? You can hide the plant and points.")
    }

    func testEditingAnOngoingRangeKeepsItsPastDays() {
        // Dec 1 to 20 is under way on Dec 10; moving "From" to Dec 12 keeps Dec 1 to 9 paused.
        let today = DayKey(year: 2026, month: 12, day: 10)
        let ongoing = TimeOffRange(start: DayKey(year: 2026, month: 12, day: 1), end: DayKey(year: 2026, month: 12, day: 20))
        let edited = TimeOffRange(start: DayKey(year: 2026, month: 12, day: 12), end: ongoing.end)
        let saved = TimeOffRange.saving(edited, in: [ongoing], today: today)
        XCTAssertEqual(saved, [TimeOffRange(start: ongoing.start, end: DayKey(year: 2026, month: 12, day: 9)), edited])
        XCTAssertTrue(TimeOffRange.contains(DayKey(year: 2026, month: 12, day: 5), in: saved))
        XCTAssertFalse(TimeOffRange.contains(today, in: saved))
        XCTAssertEqual(TimeOffRange.current(DayKey(year: 2026, month: 12, day: 15), in: saved), edited)
        // Moving "From" earlier keeps the earlier past days too.
        let earlier = TimeOffRange(start: DayKey(year: 2026, month: 12, day: 5), end: ongoing.end)
        XCTAssertEqual(TimeOffRange.saving(earlier, in: [ongoing], today: today),
                       [TimeOffRange(start: ongoing.start, end: DayKey(year: 2026, month: 12, day: 4)), earlier])
        // A future range is simply replaced.
        let future = TimeOffRange(start: DayKey(year: 2026, month: 12, day: 15), end: ongoing.end)
        let moved = TimeOffRange(start: DayKey(year: 2026, month: 12, day: 16), end: ongoing.end)
        XCTAssertEqual(TimeOffRange.saving(moved, in: [future], today: today), [moved])
    }

    func testStoreRoundTripsTimeOffAndExportsIt() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("timeoff-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = CheckInStore(fileURL: url)
        // Left out of the file while empty.
        XCTAssertFalse(String(decoding: try store.exportJSON(), as: UTF8.self).contains("timeOff"))
        let range = TimeOffRange(start: DayKey(year: 2026, month: 12, day: 20), end: DayKey(year: 2027, month: 1, day: 10))
        try store.saveTimeOff([range])
        let reopened = CheckInStore(fileURL: url)
        try reopened.load()
        XCTAssertEqual(reopened.data.timeOff, [range])
        let export = String(decoding: try reopened.exportJSON(), as: UTF8.self)
        XCTAssertTrue(export.contains("timeOff"))
        XCTAssertTrue(export.contains("2026-12-20"))
        try reopened.deleteAll()
        XCTAssertEqual(reopened.data.timeOff, [])
    }

    // MARK: - SB-02b Check-in tiles

    func testCheckInTiles() {
        XCTAssertEqual(CheckInWords.tileValue(4), "4 of 5")
        XCTAssertEqual(CheckInWords.word(CheckInWords.energy, 4), "Good")
        XCTAssertEqual(CheckInWords.accessibilityLabel(title: "Energy", value: 4, words: CheckInWords.energy), "Energy, 4 of 5, Good")
        XCTAssertEqual(CheckInWords.word(CheckInWords.sleep, 0), "")
        XCTAssertEqual(CheckInWords.sleep.count, 5)
        XCTAssertEqual(CheckInWords.mood.count, 5)
    }

    // MARK: - SB-02b No "likely" about the user's own numbers (the Android wording)

    func testOwnNumbersCopyInShiftbloom() {
        XCTAssertEqual(OwnNumbersCopy.whatIfAfter(about: 38, low: 33, high: 42, nurse: true),
                       "With this change: about 38 (between 33 and 42).")
        // A reversed range still reads low to high.
        XCTAssertEqual(OwnNumbersCopy.whatIfAfter(about: 38, low: 42, high: 33, nurse: true),
                       "With this change: about 38 (between 33 and 42).")
        XCTAssertEqual(OwnNumbersCopy.whatIfResearchNote(nurse: true),
                       "Studies measured short breaks or breathing practice against fatigue or stress, not this score, so the estimate assumes the effect on you is somewhere between none and the size seen in studies, with about half as the middle guess.")
        XCTAssertEqual(OwnNumbersCopy.outlookTag(.likelyHeavier, nurse: true), "Probably heavier")
        XCTAssertEqual(OwnNumbersCopy.outlookTag(.possiblyHeavier, nurse: true), "Could be heavier")
        XCTAssertNil(OwnNumbersCopy.outlookTag(.none, nurse: true))
        let nurseTexts: [String] = [
            OwnNumbersCopy.whatIfAfter(about: 38, low: 33, high: 42, nurse: true),
            OwnNumbersCopy.whatIfResearchNote(nurse: true),
            OwnNumbersCopy.outlookTag(.likelyHeavier, nurse: true) ?? "",
            OwnNumbersCopy.outlookTag(.possiblyHeavier, nurse: true) ?? ""
        ]
        for text in nurseTexts {
            XCTAssertFalse(text.lowercased().contains("likely"), text)
            XCTAssertFalse(text.contains("\u{2014}"), text)
        }
    }

    func testOwnNumbersCopyInBurnoutGuardIsUnchanged() {
        XCTAssertEqual(OwnNumbersCopy.whatIfAfter(about: 38, low: 33, high: 42, nurse: false),
                       "With this change: about 38 (likely between 33 and 42).")
        XCTAssertEqual(OwnNumbersCopy.whatIfResearchNote(nurse: false),
                       "Studies measured short breaks or breathing practice against fatigue or stress, not this score, so the estimate assumes the effect on you is somewhere between none and the size seen in studies, most likely about half.")
        XCTAssertEqual(OwnNumbersCopy.outlookTag(.likelyHeavier, nurse: false), "Likely heavier")
    }
}
