import Foundation
import Observation

/// App-wide state. All of it lives on this device: check-ins in a protected
/// file (see CheckInStore), preferences in UserDefaults.
@MainActor
@Observable
final class AppModel {
    private enum Keys {
        static let onboarded = "hasOnboarded"
        static let shareInsights = "shareAnonymousInsights"
        static let field = "professionalField"
        static let reminderEnabled = "reminderEnabled"
        static let reminderHour = "reminderHour"
        static let reminderMinute = "reminderMinute"
        static let weeklyRecap = "weeklyRecapEnabled"
        static let snapshotStage = "nurseSnapshotStage"
        static let myShiftsReminders = "myShiftsRemindersEnabled"
        static let goodThingsReminder = "threeGoodThingsReminderEnabled"
        static let goodThingsHour = "threeGoodThingsReminderHour"
        static let goodThingsMinute = "threeGoodThingsReminderMinute"
        static let careGoal = "careDailyGoal"
        static let streakReminder = "careStreakReminderEnabled"
        static let goalMomentDay = "careGoalMomentDay"
        static let shieldShownThrough = "careShieldShownThrough"
        static let levelUpPendingFrom = "careLevelUpPendingFrom"
        static let levelUpPendingDay = "careLevelUpPendingDay"
        static let reminderOfferMinute = "reminderOfferMinute"
        static let widgetTipShown = "nextShiftWidgetTipShown"
    }

    @ObservationIgnored private let store: CheckInStore
    @ObservationIgnored private let defaults: UserDefaults
    /// Nurse app: the first open and the review asks (docs/SHIFTBLOOM-GROWTH.md part 1), in a file
    /// of their own so they are never in Export. Nothing is written in Burnout Guard.
    @ObservationIgnored private let reviewStore: ReviewStore

    private(set) var checkIns: [CheckIn] = []
    private(set) var report: TrendReport
    private(set) var todaysNudge: Nudge?
    private(set) var today: DayKey
    private(set) var breathingDays: [DayKey] = []
    private(set) var outlook = Outlook(status: .needMoreData(have: 0, need: 14), remaining: 14)
    /// Nurse app: the burnout map's saved work profile and results (oldest first).
    private(set) var nurseProfile: NurseProfile?
    private(set) var nurseMapResults: [NurseMapResult] = []
    /// Nurse app: the "Your plan" choice for the map's projections (3 days, no changes until set).
    private(set) var nurseMapPlan: NurseMapPlanChoice = .standard
    /// Nurse app: true once the user has saved a plan choice of their own.
    private(set) var hasSavedMapPlan = false
    /// Nurse app: the shift sleep planner's last inputs and reminder switches, if used.
    private(set) var shiftSleepInputs: ShiftSleepInputs?
    /// Nurse app: My shifts from yesterday on (yesterday only for the check-in), by date; in the nurse app
    /// also the current and the previous pay period, for Hours and pay (docs/NURSE-TOOLS.md).
    private(set) var myShifts: [RosterShift] = []
    /// Nurse app: Three good things, oldest first.
    private(set) var goodThings: [GoodThingsEntry] = []
    /// Nurse app: Pay settings for Hours and pay (docs/NURSE-TOOLS.md part 1), if saved.
    private(set) var paySettings: PaySettings?
    /// Nurse app: licence and certifications, and continuing education hours (part 2).
    private(set) var credentials: [Credential] = []
    private(set) var ceEntries: [CEEntry] = []
    /// Nurse app: the line under a credential's reminder switch, if the last scheduling failed.
    private(set) var credentialReminderStatus: String?
    /// Nurse app: After a hard shift entries, private (part 3).
    private(set) var hardShifts: [HardShiftEntry] = []
    /// Nurse app: a shift the My shifts card asked the planner to load. The planner clears it.
    var plannerRequest: ShiftSleepInputs?
    /// Nurse app: the line under "Remind me before each shift", if the last scheduling failed.
    private(set) var myShiftsReminderStatus: String?
    /// Nurse app: the calendars chosen for "Import from your calendar" (docs/NURSE-CALENDAR.md part 1).
    private(set) var calendarIds: [String] = []
    /// Nurse app: milestone ids already reached and noticed, in the order seen (part 3).
    private(set) var seenMilestones: [String] = []
    /// Nurse app: the one-time "New milestone" row on Today, until tapped or Milestones is seen.
    private(set) var newMilestone: MilestoneID?
    /// Nurse app: care points events (docs/NURSE-PROGRESS.md), and the progress state on `today`.
    private(set) var careEvents: [CareEvent] = []
    private(set) var careProgress: CareProgress = .empty()
    /// Nurse app: the toast, goal moment or level-up to show after an action, until it has shown.
    var careReward: CareRewardItem?
    /// Nurse app: the day a shield was last used, shown once on Today after the app opens.
    private(set) var shieldUsedDay: DayKey?
    /// Nurse app: the reminder offered on Today after the first check-in ("Same time tomorrow?"), as a minute
    /// of the day, until it is answered (docs/SHIFTBLOOM-FIRST-WEEK.md A.4).
    private(set) var reminderOfferMinute: Int?
    /// Nurse app: the one-time tip about the Next shift widget, after the first shift is saved (E.19).
    private(set) var showsWidgetTip = false
    /// Nurse app: the first session's free look at the tabs after the free first check-in (E.20). Memory only,
    /// so the paywall comes on the next launch or when the user leaves Today.
    private(set) var freeLook = false
    /// Nurse app: the paywall showed in this app session, so a purchase came from it (D.14).
    @ObservationIgnored var paywallShown = false
    /// How many Today pages show during the free look.
    @ObservationIgnored var freeLookTodayViews = 0
    /// Nurse app: true while the subscriber's tabs show. Actions earn points only then.
    private var progressActive: Bool { activeTabViews > 0 }
    /// How many subscriber tab views are showing. A count, because when the tabs are rebuilt
    /// (newer content, `.id(content.version)`) the new one can appear before the old one disappears.
    @ObservationIgnored private var activeTabViews = 0
    /// Nurse app: the access last passed to the Next shift widget; nil until the subscription has loaded.
    @ObservationIgnored private var widgetAccess: Bool?
    /// Days a week the user chose on each What if screen (nil = the engine's default).
    var whatIfDays: [WhatIfKind: (current: Int, target: Int)] = [:]
    var errorMessage: String?

    var hasOnboarded: Bool { didSet { defaults.set(hasOnboarded, forKey: Keys.onboarded) } }
    /// Off unless the user turns it on.
    var shareAnonymousInsights: Bool { didSet { defaults.set(shareAnonymousInsights, forKey: Keys.shareInsights) } }
    var professionalField: String { didSet { defaults.set(professionalField, forKey: Keys.field) } }
    var reminderEnabled: Bool { didSet { defaults.set(reminderEnabled, forKey: Keys.reminderEnabled) } }
    var reminderHour: Int { didSet { defaults.set(reminderHour, forKey: Keys.reminderHour) } }
    var reminderMinute: Int { didSet { defaults.set(reminderMinute, forKey: Keys.reminderMinute) } }
    /// Optional Sunday evening notification. Off unless the user turns it on.
    var weeklyRecapEnabled: Bool { didSet { defaults.set(weeklyRecapEnabled, forKey: Keys.weeklyRecap) } }
    /// Nurse app: where the free burnout snapshot before the paywall stands. nil until it is offered.
    /// `.plan` is kept for this app session only (docs/SHIFTBLOOM-FIRST-WEEK.md E.20), so a relaunch goes on to
    /// the first check-in and its free look, as on Android.
    var snapshotStage: NurseSnapshotStage? {
        didSet {
            guard snapshotStage != .plan else {
                defaults.removeObject(forKey: Keys.snapshotStage)
                return
            }
            defaults.set(snapshotStage?.rawValue, forKey: Keys.snapshotStage)
        }
    }
    /// Nurse app: "Remind me before each shift". Off unless the user turns it on.
    var myShiftsRemindersEnabled: Bool {
        didSet { defaults.set(myShiftsRemindersEnabled, forKey: Keys.myShiftsReminders) }
    }
    /// Nurse app: "Remind me each evening" for Three good things. Off unless the user turns it on.
    var goodThingsReminderEnabled: Bool {
        didSet { defaults.set(goodThingsReminderEnabled, forKey: Keys.goodThingsReminder) }
    }
    var goodThingsReminderHour: Int { didSet { defaults.set(goodThingsReminderHour, forKey: Keys.goodThingsHour) } }
    var goodThingsReminderMinute: Int { didSet { defaults.set(goodThingsReminderMinute, forKey: Keys.goodThingsMinute) } }
    /// Nurse app: "Daily care goal" in Settings, 10, 20 (default), 30 or 50 points.
    var careGoal: Int {
        didSet {
            defaults.set(careGoal, forKey: Keys.careGoal)
            updateCareProgress()
        }
    }
    /// Nurse app: "Streak reminder" in Settings. Off unless the user turns it on.
    var streakReminderEnabled: Bool { didSet { defaults.set(streakReminderEnabled, forKey: Keys.streakReminder) } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let url = (try? CheckInStore.defaultFileURL())
            ?? FileManager.default.temporaryDirectory.appendingPathComponent("checkins.json")
        store = CheckInStore(fileURL: url)
        reviewStore = ReviewStore(fileURL: (try? ReviewStore.defaultFileURL())
            ?? FileManager.default.temporaryDirectory.appendingPathComponent("review.json"))
        let now = DayKey(Date())
        today = now
        report = TrendAnalyzer.report(checkIns: [], today: now)
        hasOnboarded = defaults.bool(forKey: Keys.onboarded)
        shareAnonymousInsights = defaults.bool(forKey: Keys.shareInsights)
        professionalField = defaults.string(forKey: Keys.field) ?? ""
        reminderEnabled = defaults.bool(forKey: Keys.reminderEnabled)
        reminderHour = defaults.object(forKey: Keys.reminderHour) as? Int ?? 7
        reminderMinute = defaults.object(forKey: Keys.reminderMinute) as? Int ?? 30
        weeklyRecapEnabled = defaults.bool(forKey: Keys.weeklyRecap)
        // A `.plan` stored by an earlier version is not kept across launches.
        snapshotStage = defaults.string(forKey: Keys.snapshotStage).flatMap(NurseSnapshotStage.init(rawValue:))
            .flatMap { $0 == .plan ? nil : $0 }
        reminderOfferMinute = defaults.object(forKey: Keys.reminderOfferMinute) as? Int
        myShiftsRemindersEnabled = defaults.bool(forKey: Keys.myShiftsReminders)
        goodThingsReminderEnabled = defaults.bool(forKey: Keys.goodThingsReminder)
        goodThingsReminderHour = defaults.object(forKey: Keys.goodThingsHour) as? Int ?? ThreeGoodThings.defaultReminderHour
        goodThingsReminderMinute = defaults.object(forKey: Keys.goodThingsMinute) as? Int ?? ThreeGoodThings.defaultReminderMinute
        careGoal = NurseProgress.validGoal(defaults.object(forKey: Keys.careGoal) as? Int ?? NurseProgress.defaultGoal)
        streakReminderEnabled = defaults.bool(forKey: Keys.streakReminder)
        if AppInfo.isNurse && professionalField.isEmpty {
            professionalField = ProfessionalField.nursing.rawValue
        }

        do {
            try store.load()
        } catch {
            errorMessage = "Your saved check-ins couldn't be read."
        }
        reload()
        noteNewMilestones()
        noteFirstOpen()
    }

    var todaysCheckIn: CheckIn? {
        checkIns.last { $0.day == today }
    }

    var reminderTime: Date {
        get {
            Calendar.current.date(from: DateComponents(hour: reminderHour, minute: reminderMinute)) ?? Date()
        }
        set {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            reminderHour = parts.hour ?? 7
            reminderMinute = parts.minute ?? 30
        }
    }

    /// The exact summary that would be shared this week if the user opted in.
    var insightPreview: AnonymousWeeklyInsight? {
        AnonymousWeeklyInsight.build(checkIns: checkIns, today: today,
                                     field: professionalField.isEmpty ? nil : professionalField)
    }

    func refreshForNewDay() {
        let now = DayKey(Date())
        if now != today {
            today = now
            shieldUsedDay = nil
            reload()
        }
        noteNewMilestones()
        noteShieldUsed()
        showPendingLevelUp()
        refreshStreakReminder()
        if AppInfo.isNurse { refreshGoodThingsReminder() }
    }

    func saveCheckIn(sleep: Int, energy: Int, mood: Int, bodySignals: Set<BodySignal>, hadDowntime: Bool,
                     tookLunchBreak: Bool? = nil, shift: ShiftType? = nil, shiftLength: ShiftLength? = nil,
                     stayedLate: Bool? = nil) {
        let firstCheckIn: Bool = checkIns.isEmpty
        let checkIn = CheckIn(day: today, sleep: sleep, energy: energy, mood: mood,
                              bodySignals: bodySignals, hadDowntime: hadDowntime, tookLunchBreak: tookLunchBreak,
                              shift: shift, shiftLength: shiftLength, stayedLate: stayedLate)
        var saved = false
        do {
            try store.save(checkIn)
            saved = true
            let fresh = TrendAnalyzer.report(checkIns: store.data.checkIns, today: today)
            // One nudge per day: editing today's answers keeps the nudge already shown.
            if store.nudge(on: today) == nil {
                let nudge = NudgeEngine.nudge(for: fresh, recentNudgeIDs: store.recentNudgeIDs(before: today))
                try store.setNudge(nudge, on: today)
            }
        } catch {
            errorMessage = "Your check-in couldn't be saved. Please try again."
        }
        reload()
        if saved { recordCare(.checkIn) }
        if saved && firstCheckIn { offerReminder() }
        if shareAnonymousInsights, let insight = insightPreview {
            Task { await InsightsUploader.sendIfNeeded(insight) }
        }
    }

    /// Called when the user finishes all six breaths, or a guided session. Nurse app: also a care points
    /// event (`care`), a session by default; the Breathing garden passes nil and counts as an Unwind game.
    func recordBreathing(care: CareEventKind? = .session) {
        do {
            try store.recordBreathing(on: today)
        } catch {
            errorMessage = "Your breathing session couldn't be saved."
        }
        reload()
        if let care { recordCare(care) }
    }

    /// The newest burnout map result with its factors and plan, if there is one.
    var latestMapEvaluation: NurseMapEvaluation? {
        guard let result = nurseMapResults.last, let profile = nurseProfile else { return nil }
        return NurseMapEvaluation(result: result, profile: profile)
    }

    /// True 14 days or more after the last burnout map result.
    var isMapRetakeDue: Bool {
        NurseMap.isRetakeDue(lastResult: nurseMapResults.last?.date, now: Date())
    }

    /// The check the newest result used, if there is one (docs/NURSE-MAP.md §12).
    var lastMapCheck: NurseMapCheck? { nurseMapResults.last?.check }

    /// The last Quick check's 7-item answers (nil where not asked), kept in memory only, so a
    /// Full check taken next can start from them.
    private(set) var lastQuickAnswers: [Int?]?

    /// Scores the answers, saves the profile and result on this phone, and returns the result.
    /// A Quick check's profile takes its 5 work answers and keeps what the saved profile already
    /// knew; only what isn't known is filled in as the reference does (NurseMap.quickProfile).
    @discardableResult
    func saveNurseMap(profile: NurseProfile, answers: [Int?], comparison: Int?,
                      check: NurseMapCheck = .full) -> NurseMapEvaluation? {
        let asked: NurseProfile = check == .quick ? NurseMap.quickProfile(from: profile, saved: nurseProfile) : profile
        let clean: NurseProfile = asked.normalized
        do {
            let evaluation = try NurseMap.evaluate(profile: clean, answers: answers)
            let result = NurseMapResult(evaluation, date: Date(), comparison: comparison, check: check)
            try store.saveNurseMap(profile: clean, result: result)
            lastQuickAnswers = check == .quick ? answers : nil
            reload()
            recordCare(.mapResult)
            return evaluation
        } catch {
            errorMessage = "Your burnout map couldn't be saved. Please try again."
            return nil
        }
    }

    /// "Where you could be" for the newest result and the saved plan.
    var mapProjection: NurseMapProjection? {
        guard let result = nurseMapResults.last, let profile = nurseProfile else { return nil }
        return NurseMap.project(profile: profile, score: result.cbiScore, plan: nurseMapPlan)
    }

    /// The work changes the saved profile allows, in display order.
    var mapWorkChangesAvailable: [NurseWorkChange] {
        guard let profile = nurseProfile else { return [] }
        return NurseMap.workChangesAvailable(profile)
    }

    /// "What helps", ranked for the saved profile; only the program before the map is taken.
    var whatHelps: [NurseHelpItem] {
        NurseMap.whatHelps(profile: nurseMapResults.isEmpty ? nil : nurseProfile)
    }

    /// Switches one work change in the saved projection plan, so What helps and Where you could be agree.
    func setMapPlanChange(_ change: NurseWorkChange, on: Bool) {
        setMapPlan(nurseMapPlan.setting(change, on: on))
    }

    /// Updates the projection plan at once and saves it on this phone.
    func setMapPlan(_ plan: NurseMapPlanChoice) {
        nurseMapPlan = plan
        do {
            try store.saveNurseMapPlan(plan)
            hasSavedMapPlan = true
        } catch {
            errorMessage = "Your plan couldn't be saved. Please try again."
        }
    }

    // MARK: - Free snapshot and personal paywall (nurse app)

    /// True when the snapshot flow should show: nurse app, no access, and either it was
    /// never offered and there is no saved map result, or it was started and not finished.
    func showsSnapshot(hasAccess: Bool) -> Bool {
        guard AppInfo.isNurse, !hasAccess else { return false }
        switch snapshotStage {
        case .none: return nurseMapResults.isEmpty
        case .some(.started): return true
        case .some(.plan), .some(.skipped): return false
        }
    }

    /// The snapshot's projection: 5 practice days a week and no work changes.
    var snapshotProjection: NurseMapProjection? {
        guard let result = nurseMapResults.last, let profile = nurseProfile else { return nil }
        return NurseSnapshot.projection(profile: profile, score: result.cbiScore)
    }

    /// The personal paywall's projection: the saved plan if there is one, otherwise the snapshot's.
    var paywallProjection: NurseMapProjection? {
        guard let result = nurseMapResults.last, let profile = nurseProfile else { return nil }
        return NurseMap.project(profile: profile, score: result.cbiScore, plan: paywallPlan)
    }

    /// The plan the personal paywall projects with: the saved plan if there is one, otherwise the snapshot's.
    var paywallPlan: NurseMapPlanChoice {
        NurseSnapshot.paywallPlan(saved: hasSavedMapPlan ? nurseMapPlan : nil)
    }

    // MARK: - Shift sleep planner (nurse app)

    /// The saved inputs, or the defaults from the last check-in's shift.
    func shiftSleepInputsOrDefaults(now: Date = Date()) -> ShiftSleepInputs {
        shiftSleepInputs ?? ShiftSleepInputs.defaults(lastShift: checkIns.last?.shift, now: now)
    }

    /// Saves the planner's inputs and reminder switches on this phone. `byUser`: the user changed them
    /// (not the planner loading a shift), which earns care points for a sleep plan.
    func saveShiftSleep(_ inputs: ShiftSleepInputs, byUser: Bool = false) {
        guard inputs != shiftSleepInputs else { return }
        let commuteChanged: Bool = inputs.commute != plannerCommute
        do {
            try store.saveShiftSleep(inputs)
            shiftSleepInputs = store.data.shiftSleep
            if byUser { recordCare(.sleepPlan) }
        } catch {
            errorMessage = "Your shift plan couldn't be saved. Please try again."
        }
        // My shifts use the planner's commute, so their reminders move with it.
        if commuteChanged {
            refreshMyShiftsReminders()
            refreshNextShiftWidget()
            refreshRosterTimedReminders()
        }
    }

    /// The planner's starting inputs: the next scheduled shift if there is one, else the saved inputs or defaults.
    func plannerStartingInputs(now: Date = Date()) -> ShiftSleepInputs {
        let base: ShiftSleepInputs = shiftSleepInputsOrDefaults(now: now)
        guard let next = nextScheduledShift(now: now) else { return base }
        return ShiftRoster.plannerInputs(for: next.shift, base: base, now: now)
    }

    // MARK: - My shifts (nurse app)

    /// My shifts use the planner's commute.
    var plannerCommute: Int { shiftSleepInputs?.commute ?? ShiftSleepPlanner.defaultCommute }

    /// Today and the next 13 days, planned, with night runs, quick returns and overlaps.
    var shiftSchedule: ShiftScheduleResult {
        ShiftSchedule.schedule(ShiftRoster.scheduled(myShifts, today: today, commute: plannerCommute))
    }

    /// Day offsets count from `now`'s day, not `today`, which can lag past midnight while the app stays open.
    func nextScheduledShift(now: Date = Date()) -> ScheduledShiftPlan? {
        let day = DayKey(now)
        let schedule: ShiftScheduleResult = ShiftSchedule.schedule(
            ShiftRoster.scheduled(myShifts, today: day, commute: plannerCommute))
        return ShiftRoster.nextShift(schedule, now: now)
    }

    func rosterShift(on date: DayKey) -> RosterShift? {
        ShiftRoster.shift(on: date, in: myShifts)
    }

    /// The check-in's preselected answer: yesterday's scheduled shift, if any.
    var scheduledShiftYesterday: ShiftType? {
        ShiftRoster.checkInShift(myShifts, today: today)
    }

    /// The check-in's preselected length: from yesterday's roster times, if any (docs/SHIFTBLOOM-FIRST-WEEK.md B.7).
    var scheduledShiftLengthYesterday: ShiftLength? {
        FirstWeek.checkInLength(myShifts, today: today)
    }

    /// Saves a day's shift, or clears it ("Off") when `shift` is nil, then moves the reminders.
    func setShift(_ shift: RosterShift?, on date: DayKey) {
        do {
            let wasEmpty: Bool = store.data.myShifts.isEmpty
            try store.saveMyShifts(ShiftRoster.setting(shift, on: date, in: myShifts))
            myShifts = loadedRoster()
            if shift != nil {
                recordCare(.sleepPlan)
                if wasEmpty { noteFirstShiftSaved() }
            }
        } catch {
            errorMessage = "Your shifts couldn't be saved. Please try again."
        }
        refreshMyShiftsReminders()
        refreshNextShiftWidget()
        refreshRosterTimedReminders()
    }

    /// Turns "Remind me before each shift" on or off.
    func setMyShiftsReminders(_ on: Bool) {
        myShiftsRemindersEnabled = on
        refreshMyShiftsReminders()
    }

    /// Replaces the reminders before each shift (or cancels them when the switch is off).
    func refreshMyShiftsReminders() {
        guard AppInfo.isNurse else { return }
        guard myShiftsRemindersEnabled else {
            ReminderScheduler.cancelMyShiftsReminders()
            myShiftsReminderStatus = nil
            return
        }
        let now = Date()
        // From `now`'s day (not a stale `today`), with yesterday's night shift for this morning's wind-down.
        let schedule: ShiftScheduleResult = ShiftRoster.reminderSchedule(myShifts, today: DayKey(now), commute: plannerCommute)
        let moments: [ShiftReminderMoment] = ShiftRoster.reminderMoments(schedule, now: now)
        Task {
            let allowed: Bool = await ReminderScheduler.scheduleMyShiftsReminders(moments)
            myShiftsReminderStatus = allowed ? nil : ShiftSleepReminderResult.notAllowed.message
        }
    }

    // MARK: - Next shift widget (nurse app, docs/SHIFTBLOOM-POLISH.md part 2)

    /// The subscription has loaded or the access changed: the widget shows the next shift only with access.
    func setWidgetAccess(_ hasAccess: Bool) {
        widgetAccess = hasAccess
        refreshNextShiftWidget()
    }

    /// Writes the widget's file from the roster, the planner's commute and the access, and reloads the
    /// widget when the file changed. Nothing is written before the access is known, or in Burnout Guard.
    func refreshNextShiftWidget(now: Date = Date()) {
        guard AppInfo.isNurse, let widgetAccess else { return }
        NextShiftWidgetStore.write(NextShiftWidgetData.make(roster: myShifts, commute: plannerCommute,
                                                            hasAccess: widgetAccess, now: now))
    }

    // MARK: - Your calendar (nurse app, docs/NURSE-CALENDAR.md parts 1 and 2)

    /// Dates that already have a shift in My shifts; the import leaves them alone.
    var shiftDates: Set<DayKey> { Set(myShifts.map(\.date)) }

    /// Remembers the calendars chosen for the import, by id.
    func saveCalendarIds(_ ids: [String]) {
        guard ids != calendarIds else { return }
        do {
            try store.saveCalendarIds(ids)
            calendarIds = store.data.calendarIds
        } catch {
            errorMessage = "Your calendar choice couldn't be saved. Please try again."
        }
    }

    /// Adds the chosen shifts from the calendar to My shifts and moves the reminders. Returns how many were added.
    @discardableResult
    func importShifts(_ shifts: [RosterShift]) -> Int {
        let before: Int = store.data.myShifts.count
        do {
            try store.addImportedShifts(shifts)
            myShifts = loadedRoster()
        } catch {
            errorMessage = "Your shifts couldn't be saved. Please try again."
            return 0
        }
        refreshMyShiftsReminders()
        refreshNextShiftWidget()
        refreshRosterTimedReminders()
        let added: Int = store.data.myShifts.count - before
        if added > 0 { recordCare(.sleepPlan) }
        if added > 0 && before == 0 { noteFirstShiftSaved() }
        return added
    }

    /// The shifts in the strip (today and later) as an .ics file in the temporary folder, for the share sheet.
    func shiftsCalendarFile(now: Date = Date()) throws -> URL {
        let day = DayKey(now)
        let events: [ShiftCalendarEvent] = ShiftCalendarFile.events(myShifts, today: day, commute: plannerCommute) { minute, date in
            ShiftSleepPlanner.date(ofMinute: minute, startDay: date.date()).formatted(date: .omitted, time: .shortened)
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(ShiftCalendarFile.fileName)
        try Data(ShiftCalendarFile.ics(events, now: now).utf8).write(to: url, options: [.atomic])
        return url
    }

    /// True when the strip has a shift today or later.
    var hasUpcomingShifts: Bool {
        myShifts.contains { $0.date >= today }
    }

    // MARK: - Milestones (nurse app, docs/NURSE-CALENDAR.md part 3)

    var milestoneStats: MilestoneStats {
        MilestoneStats(checkInDates: checkIns.map(\.day), mapScores: nurseMapResults.map(\.cbiScore),
                       goodThings: goodThings.reduce(0) { $0 + $1.items.count }, sessionDays: breathingDays.count,
                       plannedShifts: store.data.myShifts.count, hardShifts: hardShifts.count)
    }

    /// Milestones already seen stay reached, even when a count falls back (old shifts are dropped).
    var milestoneResult: MilestoneResult {
        NurseCalendar.keepingSeen(NurseCalendar.milestones(milestoneStats), seen: seenMilestones)
    }

    /// Reached milestones, newest first.
    var milestoneBadges: [MilestoneID] {
        NurseCalendar.badgeOrder(reached: milestoneResult.reached, seen: seenMilestones)
    }

    /// On each app open: a milestone reached since the last one shows once on Today, then counts as seen.
    func noteNewMilestones() {
        guard AppInfo.isNurse else { return }
        let fresh: [MilestoneID] = NurseCalendar.unseen(reached: milestoneResult.reached, seen: seenMilestones)
        guard let newest = fresh.first else { return }
        newMilestone = newest
        markSeen(fresh)
    }

    /// The Milestones card was shown, or the Today row tapped: nothing new is left to point at.
    func markMilestonesSeen() {
        newMilestone = nil
        guard AppInfo.isNurse else { return }
        markSeen(milestoneResult.reached)
    }

    private func markSeen(_ ids: [MilestoneID]) {
        let fresh: [String] = ids.map(\.rawValue).filter { !seenMilestones.contains($0) }
        guard !fresh.isEmpty else { return }
        try? store.markMilestonesSeen(fresh)
        seenMilestones = store.data.seenMilestones
    }

    // MARK: - Three good things (nurse app)

    var goodThingsTonight: GoodThingsEntry? {
        ThreeGoodThings.entry(on: today, in: goodThings)
    }

    var goodThingsDoneTonight: Bool {
        ThreeGoodThings.isDone(goodThings, today: today)
    }

    var goodThingsCount: Int {
        ThreeGoodThings.count(goodThings, today: today)
    }

    var recentGoodThings: [GoodThingsEntry] {
        ThreeGoodThings.recent(goodThings, today: today)
    }

    /// Saves tonight's three good things, replacing tonight's entry.
    func saveGoodThings(_ items: [GoodThing]) {
        do {
            try store.saveGoodThings(items, on: today)
            goodThings = store.data.threeGoodThings
            recordCare(.goodThings)
        } catch {
            errorMessage = "Your three good things couldn't be saved. Please try again."
        }
    }

    var goodThingsReminderTime: Date {
        get {
            Calendar.current.date(from: DateComponents(hour: goodThingsReminderHour, minute: goodThingsReminderMinute)) ?? Date()
        }
        set {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            goodThingsReminderHour = parts.hour ?? ThreeGoodThings.defaultReminderHour
            goodThingsReminderMinute = parts.minute ?? ThreeGoodThings.defaultReminderMinute
        }
    }

    /// Schedules the daily evening reminder at the chosen time, or cancels it when the switch is off.
    /// Nurse app: when a roster shift or its sleep window covers that time in the next 7 days, one reminder
    /// a day instead, moved or skipped (docs/SHIFTBLOOM-FIRST-WEEK.md B.6).
    func refreshGoodThingsReminder() {
        guard goodThingsReminderEnabled else {
            ReminderScheduler.cancelThreeGoodThingsReminder()
            return
        }
        let hour: Int = goodThingsReminderHour
        let minute: Int = goodThingsReminderMinute
        let now = Date()
        let schedule: ShiftScheduleResult = rosterReminderSchedule(now: now)
        guard AppInfo.isNurse, FirstWeek.rosterMovesReminder(minute: hour * 60 + minute, result: schedule, now: now) else {
            Task { _ = await ReminderScheduler.scheduleThreeGoodThingsReminder(hour: hour, minute: minute) }
            return
        }
        let dates: [Date] = FirstWeek.goodThingsReminderDates(minute: hour * 60 + minute, result: schedule, now: now)
        Task { _ = await ReminderScheduler.scheduleThreeGoodThingsReminders(at: dates) }
    }

    // MARK: - Hours and pay (nurse app, docs/NURSE-TOOLS.md part 1)

    /// The roster from yesterday on; in the nurse app also the current and the previous pay period.
    private func loadedRoster() -> [RosterShift] {
        guard AppInfo.isNurse else { return ShiftRoster.loaded(store.data.myShifts, today: today) }
        return ShiftRoster.loaded(store.data.myShifts, today: today, paySettings: store.data.paySettings ?? PaySettings())
    }

    /// The saved settings, or the defaults (no base rate, 30-minute break, Sunday weeks, overtime on).
    var paySettingsOrDefaults: PaySettings { paySettings ?? PaySettings() }

    /// Hours and pay for the current pay period, from My shifts (past shifts included).
    var payPeriodSummary: PayPeriodSummary {
        NurseTools.summary(shifts: myShifts, settings: paySettingsOrDefaults, today: today)
    }

    func savePaySettings(_ settings: PaySettings) {
        do {
            try store.savePaySettings(settings)
            paySettings = store.data.paySettings
            myShifts = loadedRoster()
        } catch {
            errorMessage = "Your pay settings couldn't be saved. Please try again."
        }
    }

    /// "Should I pick up this shift?": the roster without that date's shift, plus `extra`.
    func extraShift(_ extra: RosterShift) -> ExtraShiftResult {
        let others: [RosterShift] = myShifts.filter { $0.date != extra.date }
        return NurseTools.extraShift(profile: nurseProfile, shifts: others, extra: extra,
                                     rules: paySettingsOrDefaults.rules)
    }

    /// My shifts' schedule as it is, and with `extra` added, for the alerts the shift would add.
    func schedules(adding extra: RosterShift) -> (before: ShiftScheduleResult, after: ShiftScheduleResult) {
        let added: [RosterShift] = ShiftRoster.setting(extra, on: extra.date, in: myShifts)
        let before = ShiftSchedule.schedule(ShiftRoster.scheduled(myShifts, today: today, commute: plannerCommute))
        let after = ShiftSchedule.schedule(ShiftRoster.scheduled(added, today: today, commute: plannerCommute))
        return (before, after)
    }

    // MARK: - Licence and certifications (nurse app, part 2)

    var sortedCredentials: [Credential] { NurseTools.sortedCredentials(credentials) }

    func credentialStatus(_ credential: Credential) -> CredentialStatus {
        NurseTools.credentialStatus(credential, ceEntries: ceEntries, today: today)
    }

    func credential(id: String) -> Credential? {
        credentials.first { $0.id == id }
    }

    /// Adds or updates a credential ("Renewed" saves a new expiry and keeps the old entries).
    func saveCredential(_ credential: Credential) {
        do {
            try store.saveCredential(credential)
            credentials = store.data.credentials
        } catch {
            errorMessage = "Your licence or certification couldn't be saved. Please try again."
        }
        refreshCredentialReminders()
    }

    func deleteCredential(id: String) {
        do {
            try store.deleteCredential(id: id)
            credentials = store.data.credentials
            ceEntries = store.data.ceEntries
        } catch {
            errorMessage = "Your licence or certification couldn't be deleted. Please try again."
        }
        refreshCredentialReminders()
    }

    func saveCEEntry(_ entry: CEEntry) {
        do {
            try store.saveCEEntry(entry)
            ceEntries = store.data.ceEntries
            recordCare(.ceLogged)
        } catch {
            errorMessage = "Your CE hours couldn't be saved. Please try again."
        }
        refreshCredentialReminders()
    }

    func deleteCEEntry(id: String) {
        do {
            try store.deleteCEEntry(id: id)
            ceEntries = store.data.ceEntries
        } catch {
            errorMessage = "Your CE hours couldn't be deleted. Please try again."
        }
        refreshCredentialReminders()
    }

    /// Replaces every credential reminder: 9:00 on the days the engine gives, soonest first, at most 12.
    func refreshCredentialReminders() {
        guard AppInfo.isNurse else { return }
        let plan: [CredentialReminder] = NurseTools.reminderPlan(credentials, ceEntries: ceEntries, today: DayKey(Date()))
        Task {
            let allowed: Bool = await ReminderScheduler.scheduleCredentialReminders(plan)
            credentialReminderStatus = allowed ? nil : ShiftSleepReminderResult.notAllowed.message
        }
    }

    // MARK: - After a hard shift (nurse app, part 3)

    /// The next day's card: yesterday's saved entry, until "I'm OK".
    var hardShiftFollowUp: HardShiftEntry? {
        HardShift.followUp(hardShifts, today: today)
    }

    /// Saves today's entry, private and on this phone.
    func saveHardShift(feelings: Set<String>, note: String) {
        let entry = HardShiftEntry(date: today, feelings: HardShift.cleanedFeelings(feelings),
                                   note: HardShift.cleanedNote(note))
        do {
            try store.saveHardShift(entry)
            hardShifts = store.data.hardShifts
            recordCare(.hardShift)
        } catch {
            errorMessage = "Your note couldn't be saved. Please try again."
        }
    }

    /// "I'm OK" on the next day's card.
    func dismissHardShiftFollowUp() {
        guard let entry = hardShiftFollowUp else { return }
        do {
            try store.dismissHardShiftFollowUp(on: entry.date)
            hardShifts = store.data.hardShifts
        } catch {
            errorMessage = "Something went wrong. Please try again."
        }
    }

    func whatIf(_ kind: WhatIfKind) -> WhatIf {
        let chosen = whatIfDays[kind]
        switch kind {
        case .lunch, .breathing:
            return WhatIfEngine.habit(kind, checkIns: checkIns, today: today, breathingDays: breathingDays,
                                      currentDays: chosen?.current, targetDays: chosen?.target)
        case .downtime:
            return WhatIfEngine.downtime(checkIns: checkIns, today: today,
                                         currentDays: chosen?.current, targetDays: chosen?.target)
        case .sleep:
            return WhatIfEngine.sleep(checkIns: checkIns, today: today)
        }
    }

    func deleteAllData() {
        do {
            try store.deleteAll()
        } catch {
            errorMessage = "Your data couldn't be deleted. Please try again."
        }
        lastQuickAnswers = nil
        if AppInfo.isNurse {
            ReminderScheduler.cancelShiftSleepReminders()
            ReminderScheduler.cancelMyShiftsReminders()
            ReminderScheduler.cancelCredentialReminders()
            // A fresh start: the free snapshot is offered again if access lapses later.
            snapshotStage = nil
            newMilestone = nil
            ReminderScheduler.cancelStreakReminder()
            careReward = nil
            shieldUsedDay = nil
            defaults.removeObject(forKey: Keys.goalMomentDay)
            defaults.removeObject(forKey: Keys.shieldShownThrough)
            defaults.removeObject(forKey: Keys.levelUpPendingFrom)
            defaults.removeObject(forKey: Keys.levelUpPendingDay)
            reminderOfferMinute = nil
            defaults.removeObject(forKey: Keys.reminderOfferMinute)
            showsWidgetTip = false
            // The review dates go too; today counts as the first open again.
            try? reviewStore.deleteAll()
            noteFirstOpen()
        }
        reload()
        if AppInfo.isNurse { refreshGoodThingsReminder() }
    }

    func exportData() -> Data {
        (try? store.exportJSON()) ?? Data("{}".utf8)
    }

    private func reload() {
        checkIns = store.data.checkIns
        breathingDays = store.data.breathingDays
        nurseProfile = store.data.nurseProfile
        nurseMapResults = store.data.nurseMapResults
        nurseMapPlan = store.data.nurseMapPlan ?? .standard
        hasSavedMapPlan = store.data.nurseMapPlan != nil
        shiftSleepInputs = store.data.shiftSleep
        paySettings = store.data.paySettings
        myShifts = loadedRoster()
        goodThings = store.data.threeGoodThings
        credentials = store.data.credentials
        ceEntries = store.data.ceEntries
        hardShifts = store.data.hardShifts
        calendarIds = store.data.calendarIds
        seenMilestones = store.data.seenMilestones
        report = TrendAnalyzer.report(checkIns: checkIns, today: today)
        outlook = OutlookEngine.outlook(checkIns: checkIns, today: today)
        todaysNudge = store.nudge(on: today)
        careEvents = store.data.careEvents
        updateCareProgress()
        refreshNextShiftWidget()
    }

    // MARK: - Care points, streaks and your plant (nurse app, docs/NURSE-PROGRESS.md)

    private func updateCareProgress() {
        careProgress = NurseProgress.progress(events: careEvents, today: today, goal: careGoal)
    }

    /// The subscriber's tabs are showing: rebuild earlier events once, note a used shield and set the reminder.
    func activateProgress() {
        guard AppInfo.isNurse else { return }
        activeTabViews += 1
        if (try? store.backfillCareEventsIfNeeded()) == true {
            careEvents = store.data.careEvents
            updateCareProgress()
        }
        noteShieldUsed()
        showPendingLevelUp()
        refreshStreakReminder()
    }

    /// Access lapsed: actions stop earning points (they stay free where they were free).
    func deactivateProgress() {
        activeTabViews = max(0, activeTabViews - 1)
    }

    /// Records one action. Nothing is recorded outside the subscriber's nurse tabs. Shows the toast,
    /// the goal moment (once a day) or the level-up, and takes back today's streak reminder.
    func recordCare(_ kind: CareEventKind) {
        guard AppInfo.isNurse, progressActive else { return }
        let before: CareProgress = careProgress
        guard (try? store.addCareEvent(CareEvent(date: today, kind: kind))) == true else { return }
        careEvents = store.data.careEvents
        updateCareProgress()
        let shownToday: Bool = defaults.string(forKey: Keys.goalMomentDay) == today.description
        // A date with a hard-shift entry is quiet: the event counts, nothing shows (docs/SHIFTBLOOM-FIRST-WEEK.md A.1).
        let reward: CareReward = NurseProgress.reward(before: before, after: careProgress, goalMomentShownToday: shownToday,
                                                      quiet: isQuietDay)
        if reward.goalMoment { defaults.set(today.description, forKey: Keys.goalMomentDay) }
        if let held = reward.heldLevelUpFrom { holdLevelUp(from: held) }
        if !reward.isEmpty { careReward = CareRewardItem(reward: reward) }
        refreshStreakReminder()
    }

    /// A shield used since the last one shown: Today shows one quiet row.
    private func noteShieldUsed() {
        guard AppInfo.isNurse, progressActive else { return }
        let shown: DayKey? = defaults.string(forKey: Keys.shieldShownThrough).flatMap { DayKey(string: $0) }
        guard let day = NurseProgress.newShieldUsed(careProgress, shownThrough: shown) else { return }
        shieldUsedDay = day
        defaults.set(day.description, forKey: Keys.shieldShownThrough)
    }

    /// True when today's 19:00 streak reminder should be waiting: switched on, a streak, no points yet today.
    /// It moves after a roster shift or its sleep window, or skips the day (docs/SHIFTBLOOM-FIRST-WEEK.md B.6).
    private func streakReminderDue(now: Date) -> Date? {
        guard AppInfo.isNurse, progressActive, streakReminderEnabled, DayKey(now) == today,
              NurseProgress.reminderDue(careProgress),
              let fire = FirstWeek.eveningReminderDate(minute: FirstWeek.streakReminderMinute, day: 0,
                                                       result: rosterReminderSchedule(now: now), today: now),
              fire > now else { return nil }
        return fire
    }

    /// iOS can't check at 19:00, so a one-shot for today is set only while it is due, and taken back
    /// as soon as today earns points. Called on each app activation and after each action.
    func refreshStreakReminder(now: Date = Date()) {
        guard AppInfo.isNurse else { return }
        guard let fire = streakReminderDue(now: now) else {
            ReminderScheduler.cancelStreakReminder()
            return
        }
        let title: String = NurseProgress.reminderTitle(careProgress.streak)
        Task {
            await ReminderScheduler.scheduleStreakReminder(at: fire, title: title, body: NurseProgress.reminderBody)
            // Something may have been recorded while it was being scheduled.
            if streakReminderDue(now: Date()) == nil { ReminderScheduler.cancelStreakReminder() }
        }
    }
}

// MARK: - Shiftbloom growth (docs/SHIFTBLOOM-GROWTH.md)

extension AppModel {
    /// The number of milestones reached, for the share card.
    var milestonesReachedCount: Int { milestoneResult.reached.count }

    /// Nurse app: records the first open once.
    fileprivate func noteFirstOpen() {
        guard AppInfo.isNurse else { return }
        try? reviewStore.load()
        try? reviewStore.noteFirstOpen(today)
    }

    /// Nurse app: true when the store review prompt may show at this happy moment (ReviewPolicy).
    /// A yes is recorded as an ask, so the caller must then call `requestReview`.
    func reviewDue(_ moment: ReviewMoment) -> Bool {
        guard AppInfo.isNurse else { return false }
        let state: ReviewState = reviewStore.state(today: today, lastHardShift: hardShifts.map(\.date).max(),
                                                   todayMood: todaysCheckIn?.mood, streak: careProgress.streak)
        guard ReviewPolicy.shouldAsk(state, moment: moment, today: today) else { return false }
        try? reviewStore.recordAsk(on: today)
        return true
    }
}

// MARK: - Shiftbloom first week (docs/SHIFTBLOOM-FIRST-WEEK.md)

extension AppModel {
    // MARK: A.1 Quiet on a hard-shift day

    /// Today has an After a hard shift entry: care events count, but nothing celebrates.
    var isQuietDay: Bool { hardShifts.contains { $0.date == today } }

    /// Keeps a level-up from a quiet day for the next app open on a later date.
    fileprivate func holdLevelUp(from level: Int) {
        let waiting: Int? = defaults.object(forKey: Keys.levelUpPendingFrom) as? Int
        guard let from = NurseProgress.pendingLevelUp(held: level, waiting: waiting) else { return }
        defaults.set(from, forKey: Keys.levelUpPendingFrom)
        defaults.set(today.description, forKey: Keys.levelUpPendingDay)
    }

    /// On an app open on a later date (not a quiet one): the level-up that waited shows now.
    func showPendingLevelUp() {
        guard AppInfo.isNurse, progressActive, careReward == nil else { return }
        let from: Int? = defaults.object(forKey: Keys.levelUpPendingFrom) as? Int
        let heldOn: DayKey? = defaults.string(forKey: Keys.levelUpPendingDay).flatMap { DayKey(string: $0) }
        guard from != nil, let heldOn, heldOn < today, !isQuietDay else { return }
        defaults.removeObject(forKey: Keys.levelUpPendingFrom)
        defaults.removeObject(forKey: Keys.levelUpPendingDay)
        if let reward = NurseProgress.pendingLevelUpReward(from: from, heldOn: heldOn, today: today, quietToday: false,
                                                           progress: careProgress) {
            careReward = CareRewardItem(reward: reward)
        }
    }

    // MARK: A.4 The reminder after the first check-in

    /// The first check-in was saved: offer a reminder at this time, rounded to 15 minutes.
    fileprivate func offerReminder(now: Date = Date()) {
        guard AppInfo.isNurse, !reminderEnabled else { return }
        let parts = Calendar.current.dateComponents([.hour, .minute], from: now)
        let minute: Int = FirstWeek.roundedReminderMinute((parts.hour ?? 0) * 60 + (parts.minute ?? 0))
        reminderOfferMinute = minute
        defaults.set(minute, forKey: Keys.reminderOfferMinute)
    }

    /// The offer shows on Today while it is unanswered and the daily reminder is off.
    var showsReminderOffer: Bool {
        AppInfo.isNurse && reminderOfferMinute != nil && !reminderEnabled
    }

    /// The offered time, today.
    var reminderOfferTime: Date {
        let minute: Int = reminderOfferMinute ?? (reminderHour * 60 + reminderMinute)
        return Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date()) ?? Date()
    }

    /// "Remind me" or "Not now": either hides the card for good. Accepting asks for notifications first.
    func answerReminderOffer(accept: Bool, time: Date) {
        reminderOfferMinute = nil
        defaults.removeObject(forKey: Keys.reminderOfferMinute)
        guard accept else { return }
        Task {
            guard await ReminderScheduler.requestPermission() else { return }
            reminderTime = time
            reminderEnabled = true
            await ReminderScheduler.scheduleMorningReminder(hour: reminderHour, minute: reminderMinute)
        }
    }

    // MARK: B.5 and B.6 Roster-aware timing

    /// My shifts from yesterday on (a night shift still running), for reminders and the break nudge.
    func rosterReminderSchedule(now: Date = Date()) -> ShiftScheduleResult {
        guard AppInfo.isNurse else { return ShiftSchedule.schedule([]) }
        return ShiftRoster.reminderSchedule(myShifts, today: DayKey(now), commute: plannerCommute)
    }

    /// When the break nudge's reminder fires: 4 hours into the current or next shift. Nil without a roster.
    func breakReminderDate(now: Date = Date()) -> Date? {
        FirstWeek.breakReminderDate(rosterReminderSchedule(now: now), now: now)
    }

    /// A roster shift is under way now: Today hides "Three good things tonight?".
    func rosterShiftInProgress(now: Date = Date()) -> Bool {
        FirstWeek.shiftInProgress(rosterReminderSchedule(now: now), now: now) != nil
    }

    /// The roster changed: the evening reminders move around the new shifts.
    fileprivate func refreshRosterTimedReminders() {
        guard AppInfo.isNurse else { return }
        refreshGoodThingsReminder()
        refreshStreakReminder()
    }

    // MARK: D.14 The plan after paying

    /// Access began. After a purchase from the snapshot or the personal paywall without a saved plan, the
    /// snapshot's plan (5 days, no changes) is saved, so the plan does not look worse after paying.
    func accessGranted() {
        freeLook = false
        guard AppInfo.isNurse, paywallShown else { return }
        paywallShown = false
        if let plan = NurseSnapshot.planToSave(hasSavedPlan: hasSavedMapPlan, hasMapResult: !nurseMapResults.isEmpty) {
            setMapPlan(plan)
        }
    }

    // MARK: E.18 Outlook heads-up

    var outlookHeadsUp: String? {
        AppInfo.isNurse ? FirstWeek.outlookHeadsUp(shiftSchedule) : nil
    }

    // MARK: E.19 The widget tip

    fileprivate func noteFirstShiftSaved() {
        guard AppInfo.isNurse, !defaults.bool(forKey: Keys.widgetTipShown) else { return }
        defaults.set(true, forKey: Keys.widgetTipShown)
        showsWidgetTip = true
    }

    func dismissWidgetTip() {
        showsWidgetTip = false
    }

    // MARK: E.20 The free look after the first check-in

    /// The free first check-in is being saved: the tabs show for the rest of this app session.
    func startFreeLook() {
        guard AppInfo.isNurse else { return }
        freeLook = true
    }

    /// Leaving Today (another tab or a pushed screen) ends the free look, and the paywall comes up.
    func endFreeLook() {
        freeLook = false
    }

    func freeLookTodayAppeared() {
        freeLookTodayViews += 1
    }

    /// Today's page went away. A rebuild shows a new page at once, so the look ends only if none is back shortly.
    func freeLookTodayDisappeared() {
        freeLookTodayViews = max(0, freeLookTodayViews - 1)
        guard freeLook else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(300))
            if freeLookTodayViews == 0 { endFreeLook() }
        }
    }
}

/// Nurse app: one toast, goal moment or level-up to show, with its own identity.
struct CareRewardItem: Identifiable, Equatable {
    let id = UUID()
    let reward: CareReward
}

/// Nurse app: the free burnout snapshot before the paywall (docs/NURSE-HOOK.md part 1).
enum NurseSnapshotStage: String {
    /// "Start" was tapped on the intro; the questions or the Snapshot screen are showing.
    case started
    /// "Start my 12-week plan": the personal paywall comes next.
    case plan
    /// "Skip for now" or "Not now": the first check-in, then the paywall as before.
    case skipped
}
