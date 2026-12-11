import XCTest
@testable import BurnoutGuardCore

/// Hours and pay, "Should I pick up this shift?", license and certifications and After a hard shift
/// (docs/NURSE-TOOLS.md). Replays every case in evidence/golden/nurse_tools_cases.json
/// (tools/nurse_tools_engine.py), then the wording, the pay periods, the roster and the store.
final class NurseToolsTests: XCTestCase {
    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    private func golden() throws -> [String: Any] {
        let data = try Data(contentsOf: root.appendingPathComponent("evidence/golden/nurse_tools_cases.json"))
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private func num(_ x: Any?) -> Double { (x as! NSNumber).doubleValue }
    private func optionalNum(_ x: Any?) -> Double? { x == nil || x is NSNull ? nil : num(x) }
    private func day(_ s: Any?) -> DayKey { DayKey(string: s as! String)! }

    private func shift(_ o: [String: Any]) -> RosterShift {
        RosterShift(date: day(o["date"]), kind: ShiftSleepKind(rawValue: o["kind"] as! String)!,
                    start: o["start"] as! Int, end: o["end"] as! Int)
    }

    private func rules(_ o: [String: Any]) -> PayRules {
        PayRules(baseRate: num(o["baseRate"]), eveningDiff: num(o["eveningDiff"]), nightDiff: num(o["nightDiff"]),
                 weekendDiff: num(o["weekendDiff"]), unpaidBreak: o["unpaidBreak"] as! Int,
                 weekStarts: o["weekStarts"] as! Int, overtime: o["overtime"] as! Bool)
    }

    private func profile(_ x: Any?) -> NurseProfile? {
        guard let o = x as? [String: Any] else { return nil }
        return NurseProfile(sex: NurseSex(rawValue: o["sex"] as! String)!, age: o["age"] as! Int,
                            yearsInNursing: o["yearsInNursing"] as! Int, hoursPerWeek: o["hoursPerWeek"] as! Int,
                            setting: NurseSetting(rawValue: o["setting"] as! String)!,
                            directCare: o["directCare"] as! Bool,
                            shiftLength: ShiftLength(rawValue: o["shiftLength"] as! String),
                            breaks: BreakAccess(rawValue: o["breaks"] as! String)!,
                            patientsPerNurse: o["patientsPerNurse"] as? Int)
    }

    // MARK: - Golden cases

    func testGoldenPayCases() throws {
        let cases = try XCTUnwrap(golden()["payCases"] as? [[String: Any]])
        XCTAssertEqual(cases.count, 8)
        for c in cases {
            let name = c["name"] as! String
            let result = NurseTools.pay((c["shifts"] as! [[String: Any]]).map(shift), rules: rules(c["settings"] as! [String: Any]))
            let e = c["expected"] as! [String: Any]
            XCTAssertEqual(result.minutes, e["minutes"] as? Int, name)
            XCTAssertEqual(result.regularMinutes, e["regularMinutes"] as? Int, name)
            XCTAssertEqual(result.overtimeMinutes, e["overtimeMinutes"] as? Int, name)
            XCTAssertEqual(result.baseCents, e["baseCents"] as? Int, name)
            XCTAssertEqual(result.overtimeCents, e["overtimeCents"] as? Int, name)
            XCTAssertEqual(result.differentialCents, e["differentialCents"] as? Int, name)
            XCTAssertEqual(result.totalCents, e["totalCents"] as? Int, name)
            let weeks = (e["weeks"] as! [[String: Any]]).map {
                PayWeek(week: $0["week"] as! Int, minutes: $0["minutes"] as! Int, overtimeMinutes: $0["overtimeMinutes"] as! Int)
            }
            XCTAssertEqual(result.weeks, weeks, name)
        }
    }

    func testGoldenExtraShiftCases() throws {
        let cases = try XCTUnwrap(golden()["extraShiftCases"] as? [[String: Any]])
        XCTAssertEqual(cases.count, 5)
        for c in cases {
            let name = c["name"] as! String
            let result = NurseTools.extraShift(profile: profile(c["profile"]),
                                               shifts: (c["shifts"] as! [[String: Any]]).map(shift),
                                               extra: shift(c["extra"] as! [String: Any]),
                                               rules: rules(c["settings"] as! [String: Any]))
            let e = c["expected"] as! [String: Any]
            XCTAssertEqual(result.addedMinutes, e["addedMinutes"] as? Int, name)
            XCTAssertEqual(result.addedCents, e["addedCents"] as? Int, name)
            XCTAssertEqual(result.weekMinutesBefore, e["weekMinutesBefore"] as? Int, name)
            XCTAssertEqual(result.weekMinutesAfter, e["weekMinutesAfter"] as? Int, name)
            XCTAssertEqual(result.hoursPerWeekBefore, (e["hoursPerWeekBefore"] as? NSNumber)?.intValue, name)
            XCTAssertEqual(result.hoursPerWeekAfter, (e["hoursPerWeekAfter"] as? NSNumber)?.intValue, name)
            for (got, want) in [(result.pctBefore, optionalNum(e["pctBefore"])), (result.pctAfter, optionalNum(e["pctAfter"]))] {
                if let want {
                    XCTAssertEqual(try XCTUnwrap(got, name), want, accuracy: 1e-9, name)
                } else {
                    XCTAssertNil(got, name)
                }
            }
        }
    }

    func testGoldenCredentialCases() throws {
        let cases = try XCTUnwrap(golden()["credentialCases"] as? [[String: Any]])
        XCTAssertEqual(cases.count, 6)
        for c in cases {
            let name = c["name"] as! String
            let o = c["credential"] as! [String: Any]
            let cred = Credential(id: o["id"] as! String, name: o["name"] as! String, expires: day(o["expires"]),
                                  ceHoursRequired: optionalNum(o["ceHoursRequired"]),
                                  cycleYears: (o["cycleYears"] as? Int) ?? 2)
            let entries = (c["ceEntries"] as! [[String: Any]]).map {
                CEEntry(credentialId: $0["credentialId"] as! String, date: day($0["date"]), hours: num($0["hours"]))
            }
            let status = NurseTools.credentialStatus(cred, ceEntries: entries, today: day(c["today"]))
            let e = c["expected"] as! [String: Any]
            XCTAssertEqual(status.daysLeft, e["daysLeft"] as? Int, name)
            XCTAssertEqual(status.state.rawValue, e["state"] as? String, name)
            XCTAssertEqual(status.ceHours, num(e["ceHours"]), accuracy: 1e-9, name)
            XCTAssertEqual(status.ceRemaining == nil, optionalNum(e["ceRemaining"]) == nil, name)
            if let want = optionalNum(e["ceRemaining"]) {
                XCTAssertEqual(try XCTUnwrap(status.ceRemaining), want, accuracy: 1e-9, name)
            }
            XCTAssertEqual(status.hoursPerMonth, optionalNum(e["hoursPerMonth"]), name)
            XCTAssertEqual(status.reminders.map(\.description), e["reminders"] as? [String], name)
        }
    }

    // MARK: - Engine details

    func testHelpersBehaveLikePython() {
        XCTAssertEqual(NurseTools.cents(0.125), 13)
        XCTAssertEqual(NurseTools.cents(-0.125), -13)
        XCTAssertEqual(NurseTools.cents(1.004), 100)
        XCTAssertEqual(NurseTools.floorDiv(-1, 7), -1)
        XCTAssertEqual(NurseTools.floorMod(-1, 7), 6)
        XCTAssertEqual(NurseTools.pythonFloorDiv(-12.5 / 6.77, 0.5), -4)
        XCTAssertEqual(NurseTools.pythonFloorDiv(-1.0, 0.5), -2)
        XCTAssertEqual(DayKey(year: 2026, month: 12, day: 7).weekdayIndex, 0)      // Monday
        XCTAssertEqual(DayKey(year: 2026, month: 12, day: 6).weekdayIndex, 6)      // Sunday
        XCTAssertEqual(DayKey(year: 1969, month: 12, day: 31).weekdayIndex, 2)     // Wednesday
        XCTAssertEqual(DayKey(year: 2028, month: 2, day: 29).addingYears(-3), DayKey(year: 2025, month: 2, day: 28))
        XCTAssertEqual(DayKey(year: 2028, month: 2, day: 29).addingYears(-4), DayKey(year: 2024, month: 2, day: 29))
        XCTAssertEqual(NurseTools.weekStart(of: DayKey(year: 2026, month: 12, day: 9), weekStarts: 6),
                       DayKey(year: 2026, month: 12, day: 6))
        XCTAssertEqual(NurseTools.weekStart(of: DayKey(year: 2026, month: 12, day: 6), weekStarts: 0),
                       DayKey(year: 2026, month: 11, day: 30))
    }

    func testExtraShiftReportsTheOvertimeItAdds() {
        let rules = PayRules(baseRate: 42.5)
        let n = { (d: Int) in RosterShift(date: DayKey(year: 2026, month: 12, day: d), kind: .night, start: 1140, end: 420) }
        let r = NurseTools.extraShift(profile: nil, shifts: [n(7), n(8), n(9)], extra: n(11), rules: rules)
        XCTAssertEqual(r.addedOvertimeMinutes, 360)
        let quiet = NurseTools.extraShift(profile: nil, shifts: [n(7)], extra: n(9), rules: rules)
        XCTAssertEqual(quiet.addedOvertimeMinutes, 0)
    }

    func testPayPeriodsAndSummary() {
        let today = DayKey(year: 2026, month: 12, day: 10)
        var settings = PaySettings(baseRateCents: 4250, periodStart: DayKey(year: 2026, month: 12, day: 6))
        var period = NurseTools.period(containing: today, settings: settings)
        XCTAssertEqual(period.start, DayKey(year: 2026, month: 12, day: 6))
        XCTAssertEqual(period.end, DayKey(year: 2026, month: 12, day: 19))
        XCTAssertEqual(NurseTools.previousPeriodStart(today: today, settings: settings), DayKey(year: 2026, month: 11, day: 22))
        // A start date in the future still counts back in whole periods.
        settings.periodStart = DayKey(year: 2027, month: 1, day: 3)
        period = NurseTools.period(containing: today, settings: settings)
        XCTAssertEqual(period.start, DayKey(year: 2026, month: 12, day: 6))
        settings.period = .weekly
        period = NurseTools.period(containing: today, settings: settings)
        XCTAssertEqual(period.start, DayKey(year: 2026, month: 12, day: 6))
        XCTAssertEqual(period.end, DayKey(year: 2026, month: 12, day: 12))
        // Without a start date: two-week periods from a fixed Sunday.
        XCTAssertEqual(NurseTools.period(containing: today, settings: PaySettings()).start, DayKey(year: 2026, month: 12, day: 6))

        settings = PaySettings(baseRateCents: 4250, periodStart: DayKey(year: 2026, month: 12, day: 6))
        let n = { (d: Int) in RosterShift(date: DayKey(year: 2026, month: 12, day: d), kind: .night, start: 1140, end: 420) }
        let shifts = [n(1), n(7), n(8), n(9), n(10), n(14)]
        let summary = NurseTools.summary(shifts: shifts, settings: settings, today: today)
        XCTAssertEqual(summary.result.minutes, 5 * 690)
        XCTAssertEqual(summary.weeks.map(\.start), [DayKey(year: 2026, month: 12, day: 6), DayKey(year: 2026, month: 12, day: 13)])
        XCTAssertEqual(summary.weeks.map(\.minutes), [2760, 690])
        XCTAssertEqual(summary.weeks.map(\.overtimeMinutes), [360, 0])
        XCTAssertFalse(summary.showsBurnoutLine)
        let heavy = NurseTools.summary(shifts: shifts + [n(11)], settings: settings, today: today)
        XCTAssertTrue(heavy.showsBurnoutLine)
        XCTAssertEqual(PaySettings().rules, PayRules(baseRate: 0))
        XCTAssertEqual(PaySettings(baseRateCents: 3817).rules.baseRate, 38.17)
        XCTAssertFalse(PaySettings().hasBaseRate)
    }

    func testRosterKeepsCurrentAndPreviousPayPeriod() {
        let today = DayKey(year: 2026, month: 12, day: 10)
        let settings = PaySettings(periodStart: DayKey(year: 2026, month: 12, day: 6))
        let s = { (d: DayKey) in RosterShift.defaults(date: d, kind: .day) }
        let tooOld = s(DayKey(year: 2026, month: 11, day: 21))
        let previous = s(DayKey(year: 2026, month: 11, day: 22))
        let current = s(DayKey(year: 2026, month: 12, day: 7))
        let ahead = s(DayKey(year: 2026, month: 12, day: 12))
        XCTAssertEqual(ShiftRoster.loaded([ahead, tooOld, current, previous], today: today, paySettings: settings),
                       [previous, current, ahead])
        // The plain load still keeps only yesterday on.
        XCTAssertEqual(ShiftRoster.loaded([ahead, tooOld, current, previous], today: today), [ahead])
    }

    // MARK: - Wording

    func testPayWording() {
        XCTAssertEqual(PayText.hours(2760), "46")
        XCTAssertEqual(PayText.hours(690), "11.5")
        XCTAssertEqual(PayText.hours(0), "0")
        XCTAssertEqual(PayText.hours(61), "1")
        XCTAssertEqual(PayText.hours(63), "1.1")
        XCTAssertEqual(PayText.hoursTotal(2760), "46 hours")
        XCTAssertEqual(PayText.hoursTotal(60), "1 hour")
        XCTAssertEqual(PayText.periodLabel(start: "Dec 6", end: "Dec 19"), "Dec 6 to Dec 19")
        XCTAssertEqual(PayText.split(regularMinutes: 2400, overtimeMinutes: 360), "40 regular, 6 overtime")
        XCTAssertEqual(PayText.split(regularMinutes: 2070, overtimeMinutes: 0), "34.5 regular")
        XCTAssertEqual(PayText.about("$2,301.00"), "About $2,301.00 before tax")
        XCTAssertEqual(PayText.weekRow(weekOf: "Dec 6", minutes: 2760, overtimeMinutes: 360), "Week of Dec 6: 46 hours (6 overtime)")
        XCTAssertEqual(PayText.weekRow(weekOf: "Dec 13", minutes: 690, overtimeMinutes: 0), "Week of Dec 13: 11.5 hours")
        XCTAssertEqual(PayText.burnoutLine,
                       "Weeks over 48 hours go with more burnout in the national survey. Protect your days off after this one.")
        XCTAssertNotNil(NurseFindings.bundled.hard.first { $0.id == PayText.burnoutFindingID })
        XCTAssertEqual(PayText.added(minutes: 690, money: "$670.87"), "+11.5 hours, about +$670.87 before tax")
        XCTAssertEqual(PayText.added(minutes: 690, money: nil), "+11.5 hours")
        XCTAssertEqual(PayText.overtimeShare(360), "6 of those hours are overtime.")
        XCTAssertEqual(PayText.weekChange(beforeMinutes: 2070, afterMinutes: 2760), "That week: 34.5 hours, then 46.")
        XCTAssertEqual(PayText.mapLine(pctBefore: 69.46, pctAfter: 92.61),
                       "If extra shifts like this became a weekly habit: your work load would go from heavier than 69 to heavier than 93 of 100 US nurses.")
        XCTAssertEqual(PayText.extraFooter, "Your call. Extra money can matter a lot; so can rest.")
        XCTAssertEqual(PayText.weekdayChoices.first?.name, "Sunday")
        XCTAssertEqual(PayText.weekdayChoices.first?.value, PaySettings.sunday)
    }

    func testCredentialWording() {
        XCTAssertEqual(CredentialText.chip(daysLeft: -6), "Expired")
        XCTAssertEqual(CredentialText.chip(daysLeft: 0), "0 days left")
        XCTAssertEqual(CredentialText.chip(daysLeft: 1), "1 day left")
        XCTAssertEqual(CredentialText.chip(daysLeft: 25), "25 days left")
        XCTAssertEqual(CredentialText.chip(daysLeft: 90), "90 days left")
        XCTAssertEqual(CredentialText.chip(daysLeft: 206), "7 months left")
        XCTAssertEqual(CredentialText.expires("Jun 30, 2027"), "Expires Jun 30, 2027")
        XCTAssertEqual(CredentialText.progress(done: 17.5, need: 30), "17.5 of 30 CE hours")
        XCTAssertEqual(CredentialText.progress(done: 7.25, need: 30), "7.25 of 30 CE hours")
        XCTAssertEqual(CredentialText.progressFraction(done: 45, need: 30), 1)
        XCTAssertEqual(CredentialText.pace(2), "2 hours a month to finish on time")
        XCTAssertEqual(CredentialText.pace(1.5), "1.5 hours a month to finish on time")
        XCTAssertNil(CredentialText.pace(0))
        XCTAssertNil(CredentialText.pace(nil))
        XCTAssertEqual(CredentialText.reminderTitle(name: "RN license", daysBefore: 30), "RN license expires in 30 days")
        XCTAssertEqual(CredentialText.reminderBody(ceRemaining: nil), "Renewal coming up. Open the app to see what's left.")
        XCTAssertEqual(CredentialText.reminderBody(ceRemaining: 0), "Renewal coming up. Open the app to see what's left.")
        XCTAssertEqual(CredentialText.reminderBody(ceRemaining: 12.5), "12.5 CE hours still to go. Open the app to plan them.")
        XCTAssertEqual(CredentialText.quarterHours(1.3), 1.25)
        XCTAssertEqual(CredentialText.quickPicks.count, 8)
        XCTAssertEqual(CredentialText.cycle(2), "Renewal cycle: 2 years")
    }

    func testCredentialSortingCycleAndNextReminder() {
        let today = DayKey(year: 2026, month: 12, day: 6)
        let rn = Credential(id: "rn", name: "RN license", expires: DayKey(year: 2027, month: 6, day: 30), ceHoursRequired: 30)
        let bls = Credential(id: "bls", name: "BLS", expires: DayKey(year: 2027, month: 2, day: 1))
        XCTAssertEqual(NurseTools.sortedCredentials([rn, bls]).map(\.id), ["bls", "rn"])
        let entries = [CEEntry(credentialId: "rn", date: DayKey(year: 2025, month: 6, day: 30), hours: 20),
                       CEEntry(credentialId: "rn", date: DayKey(year: 2026, month: 3, day: 15), hours: 7.5),
                       CEEntry(credentialId: "bls", date: DayKey(year: 2026, month: 4, day: 1), hours: 3)]
        XCTAssertEqual(NurseTools.cycleEntries(rn, ceEntries: entries).map(\.hours), [7.5])
        let next = NurseTools.nextReminder(rn, today: today)
        XCTAssertEqual(next?.date, DayKey(year: 2027, month: 4, day: 1))
        XCTAssertEqual(next?.daysBefore, 90)
        XCTAssertEqual(NurseTools.nextReminder(rn, today: DayKey(year: 2027, month: 6, day: 1))?.daysBefore, 7)
        XCTAssertNil(NurseTools.nextReminder(rn, today: DayKey(year: 2027, month: 6, day: 23)))
        var off = rn
        off.remindersOn = false
        XCTAssertNil(NurseTools.nextReminder(off, today: today))
    }

    func testReminderPlanIsSoonestFirstAndCapped() {
        let today = DayKey(year: 2026, month: 12, day: 6)
        let rn = Credential(id: "rn", name: "RN license", expires: DayKey(year: 2027, month: 6, day: 30), ceHoursRequired: 30)
        let bls = Credential(id: "bls", name: "BLS", expires: DayKey(year: 2027, month: 2, day: 1))
        var off = Credential(id: "acls", name: "ACLS", expires: DayKey(year: 2027, month: 1, day: 1))
        off.remindersOn = false
        let entries = [CEEntry(credentialId: "rn", date: DayKey(year: 2026, month: 3, day: 15), hours: 17.5)]
        let plan = NurseTools.reminderPlan([rn, bls, off], ceEntries: entries, today: today)
        XCTAssertEqual(plan.map(\.identifier), ["credential-reminder-bls-30", "credential-reminder-bls-7",
                                                "credential-reminder-rn-90", "credential-reminder-rn-30",
                                                "credential-reminder-rn-7"])
        XCTAssertEqual(plan.first?.title, "BLS expires in 30 days")
        XCTAssertEqual(plan.first?.body, "Renewal coming up. Open the app to see what's left.")
        XCTAssertEqual(plan.last?.body, "12.5 CE hours still to go. Open the app to plan them.")
        XCTAssertEqual(plan.first?.date, DayKey(year: 2027, month: 1, day: 2))
        XCTAssertEqual(NurseTools.reminderPlan([rn, bls], ceEntries: [], today: today, limit: 2).map(\.credentialId), ["bls", "bls"])
        let many = (0..<30).map { Credential(id: "c\($0)", name: "C", expires: DayKey(year: 2028, month: 1, day: 1)) }
        XCTAssertEqual(NurseTools.reminderPlan(many, ceEntries: [], today: today).count, NurseTools.maxCredentialReminders)
    }

    func testAddedAlerts() {
        let a = ShiftAlert(kind: .quickReturn, day: 1, text: "A", evidenceIDs: [])
        let b = ShiftAlert(kind: .nightRun, day: 2, text: "B", evidenceIDs: [])
        XCTAssertEqual(NurseTools.addedAlerts(before: [a], after: [a, b]), [b])
        XCTAssertEqual(NurseTools.addedAlerts(before: [a, b], after: [a]), [])
    }

    // MARK: - After a hard shift

    func testHardShiftFlowAndFollowUp() {
        let today = DayKey(year: 2026, month: 12, day: 6)
        XCTAssertEqual(HardShift.feelings, ["Sad", "Shaken", "Numb", "Angry", "Guilty", "Exhausted", "OK, actually"])
        XCTAssertEqual(HardShift.cleanedFeelings(["Numb", "Sad", "Unknown"]), ["Sad", "Numb"])
        XCTAssertNil(HardShift.cleanedNote("  \n"))
        XCTAssertEqual(HardShift.cleanedNote(String(repeating: "a", count: 600))?.count, 500)
        XCTAssertTrue(HardShift.showsCheckInLink(mood: 1))
        XCTAssertFalse(HardShift.showsCheckInLink(mood: 2))
        XCTAssertFalse(HardShift.showsCheckInLink(mood: nil))
        XCTAssertEqual(HardShift.pauseSeconds, 45)
        XCTAssertEqual(HardShift.evidenceID, "the-pause-code-blue")
        XCTAssertNotNil(EvidenceLibrary.entry(HardShift.evidenceID))

        var entries = HardShift.saving(HardShiftEntry(date: today.adding(days: -1), feelings: ["Sad"]), in: [])
        entries = HardShift.saving(HardShiftEntry(date: today.adding(days: -1), feelings: ["Numb"], note: "Hard night"), in: entries)
        XCTAssertEqual(entries.count, 1)
        XCTAssertEqual(HardShift.followUp(entries, today: today)?.feelings, ["Numb"])
        // A later pass that day saved with nothing picked or written keeps the earlier note and feelings.
        entries = HardShift.saving(HardShiftEntry(date: today.adding(days: -1)), in: entries)
        XCTAssertEqual(entries.count, 1)
        XCTAssertEqual(entries[0].note, "Hard night")
        XCTAssertEqual(entries[0].feelings, ["Numb"])
        entries = HardShift.saving(HardShiftEntry(date: today.adding(days: -1), feelings: ["Sad"], note: "Later"), in: entries)
        XCTAssertEqual(entries[0].note, "Later")
        XCTAssertEqual(entries[0].feelings, ["Sad"])
        XCTAssertNil(HardShift.followUp(entries, today: today.adding(days: 1)))
        entries = HardShift.dismissingFollowUp(on: today.adding(days: -1), in: entries)
        XCTAssertNil(HardShift.followUp(entries, today: today))
    }

    // MARK: - Store

    func testStoreSavesExportsAndDeletesNurseTools() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("tools-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = CheckInStore(fileURL: url)
        // Nothing new in the export until used.
        var exported = String(decoding: try store.exportJSON(), as: UTF8.self)
        for key in ["paySettings", "credentials", "ceEntries", "hardShifts"] {
            XCTAssertFalse(exported.contains(key), key)
        }

        let today = DayKey(year: 2026, month: 12, day: 6)
        let rn = Credential(id: "rn", name: "RN license", expires: DayKey(year: 2027, month: 6, day: 30), ceHoursRequired: 30)
        try store.savePaySettings(PaySettings(baseRateCents: 4250, periodStart: today))
        try store.saveCredential(rn)
        try store.saveCredential(Credential(id: "bls", name: "BLS", expires: DayKey(year: 2027, month: 2, day: 1)))
        try store.saveCEEntry(CEEntry(id: "ce1", credentialId: "rn", date: today, title: "Pain care", provider: "Board", hours: 2.5))
        try store.saveCEEntry(CEEntry(id: "ce2", credentialId: "bls", date: today, hours: 1))
        try store.saveHardShift(HardShiftEntry(date: today, feelings: ["Shaken"], note: "Code at 3"))
        var renewed = rn
        renewed.expires = DayKey(year: 2029, month: 6, day: 30)
        try store.saveCredential(renewed)

        let reloaded = CheckInStore(fileURL: url)
        try reloaded.load()
        XCTAssertEqual(reloaded.data.paySettings?.baseRateCents, 4250)
        XCTAssertEqual(reloaded.data.credentials.map(\.id), ["bls", "rn"])
        XCTAssertEqual(reloaded.data.credentials.last?.expires, DayKey(year: 2029, month: 6, day: 30))
        XCTAssertEqual(reloaded.data.ceEntries.count, 2)
        XCTAssertEqual(reloaded.data.hardShifts, [HardShiftEntry(date: today, feelings: ["Shaken"], note: "Code at 3")])
        exported = String(decoding: try reloaded.exportJSON(), as: UTF8.self)
        for key in ["paySettings", "credentials", "ceEntries", "hardShifts", "Code at 3"] {
            XCTAssertTrue(exported.contains(key), key)
        }

        try reloaded.deleteCredential(id: "bls")
        XCTAssertEqual(reloaded.data.ceEntries.map(\.id), ["ce1"])
        try reloaded.deleteCEEntry(id: "ce1")
        XCTAssertTrue(reloaded.data.ceEntries.isEmpty)
        try reloaded.dismissHardShiftFollowUp(on: today)
        XCTAssertEqual(reloaded.data.hardShifts.first?.followUpDone, true)

        try reloaded.deleteAll()
        let fresh = CheckInStore(fileURL: url)
        try fresh.load()
        XCTAssertNil(fresh.data.paySettings)
        XCTAssertTrue(fresh.data.credentials.isEmpty)
        XCTAssertTrue(fresh.data.hardShifts.isEmpty)
    }

    func testOldFilesDecodeWithoutTheNewKeys() throws {
        let json = #"{"version":1,"checkIns":[],"nudges":[]}"#
        let decoded = try JSONDecoder().decode(StoredData.self, from: Data(json.utf8))
        XCTAssertNil(decoded.paySettings)
        XCTAssertTrue(decoded.credentials.isEmpty)
        let settings = try JSONDecoder().decode(PaySettings.self, from: Data(#"{"baseRateCents":4000}"#.utf8))
        XCTAssertEqual(settings.unpaidBreak, 30)
        XCTAssertEqual(settings.weekStarts, 6)
        XCTAssertTrue(settings.overtime)
    }
}
