import SwiftUI

// Hours and pay (docs/NURSE-TOOLS.md part 1), Nurse Burnout Guard only, for subscribers: the card on
// Insights under Your month, and Pay settings. The numbers come from NurseTools in
// BurnoutGuardCore/NurseTools.swift, the wording from PayText. Money is stored as integer cents and
// shown in the phone's currency. Everything is an estimate and stays on the phone.
// Bodies are kept small with typed helpers so the type checker stays fast.

/// Money in the phone's currency.
enum Money {
    static var currencyCode: String { Locale.current.currency?.identifier ?? "USD" }

    static func decimal(cents: Int) -> Decimal { Decimal(cents) / 100 }

    static func format(cents: Int) -> String {
        decimal(cents: cents).formatted(.currency(code: currencyCode).locale(Locale.current))
    }

    /// Whole cents, rounded half away from zero.
    static func cents(_ value: Decimal) -> Int {
        var scaled: Decimal = value * 100
        var rounded = Decimal()
        NSDecimalRound(&rounded, &scaled, 0, .plain)
        return NSDecimalNumber(decimal: rounded).intValue
    }
}

/// "Dec 6".
private func shortDay(_ day: DayKey) -> String {
    day.date().formatted(.dateTime.month(.abbreviated).day())
}

// MARK: - The card

/// Subscribers only; nothing shows without access.
struct HoursPayCard: View {
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppModel.self) private var model

    var body: some View {
        if subscriptions.hasAccess {
            HoursPayContent(summary: model.payPeriodSummary, hasRate: model.paySettingsOrDefaults.hasBaseRate)
        }
    }
}

private struct HoursPayContent: View {
    let summary: PayPeriodSummary
    let hasRate: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HoursPayTitle(period: summary.period)
            HoursPayTotals(result: summary.result)
            HoursPayMoney(totalCents: summary.result.totalCents, hasRate: hasRate)
            HoursPayWeeks(weeks: summary.weeks)
            if summary.showsBurnoutLine {
                HoursPayBurnoutLine()
            }
            HoursPayLinks()
        }
        .card()
    }
}

private struct HoursPayTitle: View {
    let period: PayPeriod

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            NurseEyebrow(text: PayText.title, section: .insights)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            Text(PayText.periodLabel(start: shortDay(period.start), end: shortDay(period.end)))
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.trailing)
        }
    }
}

/// "46 hours", then "40 regular, 6 overtime".
private struct HoursPayTotals: View {
    let result: PayResult

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(PayText.hoursTotal(result.minutes))
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Theme.text)
            Text(PayText.split(regularMinutes: result.regularMinutes, overtimeMinutes: result.overtimeMinutes))
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
        }
        .accessibilityElement(children: .combine)
    }
}

/// "About {money} before tax" and the estimate line, or "Add your pay rate to see an estimate."
private struct HoursPayMoney: View {
    let totalCents: Int
    let hasRate: Bool

    var body: some View {
        if hasRate {
            VStack(alignment: .leading, spacing: 2) {
                Text(PayText.about(Money.format(cents: totalCents)))
                    .font(.headline)
                    .foregroundStyle(Theme.text)
                Text(PayText.estimateLine)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
        } else {
            Text(PayText.addRateLine)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// One row a week: "Week of Dec 6: 46 hours (6 overtime)".
private struct HoursPayWeeks: View {
    let weeks: [PayPeriodSummary.Week]

    var body: some View {
        ForEach(weeks, id: \.start) { week in
            Text(PayText.weekRow(weekOf: shortDay(week.start), minutes: week.minutes,
                                 overtimeMinutes: week.overtimeMinutes))
                .font(.subheadline)
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// The burnout line, with the hours finding as its source.
private struct HoursPayBurnoutLine: View {
    private var finding: NurseFinding? {
        NurseFindings.bundled.hard.first { $0.id == PayText.burnoutFindingID }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(PayText.burnoutLine)
                .font(.subheadline)
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
            if let finding, let url = URL(string: finding.url) {
                Link(destination: url) {
                    Text("Source: \(finding.source)")
                        .font(.caption)
                        .foregroundStyle(Theme.ink(.today))
                        .multilineTextAlignment(.leading)
                        .frame(minHeight: 44, alignment: .leading)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.tint(.today), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct HoursPayLinks: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            NavigationLink { ExtraShiftView(date: nil, onFinish: nil) } label: {
                TextLinkLabel(text: PayText.extraTitle, section: .insights)
            }
            .buttonStyle(.plain)
            NavigationLink { PaySettingsView() } label: {
                TextLinkLabel(text: PayText.settingsTitle, section: .insights)
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Pay settings

/// All optional. Every change is saved on the phone at once.
struct PaySettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var draft = PaySettings()
    @State private var loaded = false

    var body: some View {
        Form {
            PayRatesSection(draft: $draft)
            PayBreakSection(draft: $draft)
            PayPeriodSection(draft: $draft)
            PayOvertimeSection(draft: $draft)
        }
        .scrollContentBackground(.hidden)
        .screenBackground()
        .navigationTitle(PayText.settingsTitle)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: load)
        .onChange(of: draft) { _, newValue in
            if loaded { model.savePaySettings(newValue) }
        }
    }

    private func load() {
        guard !loaded else { return }
        var settings: PaySettings = model.paySettingsOrDefaults
        if settings.periodStart == nil {
            settings.periodStart = NurseTools.period(containing: model.today, settings: settings).start
        }
        draft = settings
        loaded = true
    }
}

private struct PayRatesSection: View {
    @Binding var draft: PaySettings

    var body: some View {
        Section {
            MoneyField(title: "Base rate per hour", cents: $draft.baseRateCents)
            MoneyField(title: "Evening differential per hour", cents: optional($draft.eveningDiffCents))
            MoneyField(title: "Night differential per hour", cents: optional($draft.nightDiffCents))
            MoneyField(title: "Weekend differential per hour", cents: optional($draft.weekendDiffCents))
        }
    }

    /// A required amount edited as an optional one: clearing it means 0.
    private func optional(_ binding: Binding<Int>) -> Binding<Int?> {
        Binding<Int?>(
            get: { binding.wrappedValue == 0 ? nil : binding.wrappedValue },
            set: { binding.wrappedValue = max(0, $0 ?? 0) }
        )
    }
}

/// An amount in the phone's currency, stored as cents.
private struct MoneyField: View {
    let title: String
    @Binding var cents: Int?

    private var value: Binding<Decimal?> {
        Binding<Decimal?>(
            get: { cents.map(Money.decimal(cents:)) },
            set: { newValue in
                let c: Int? = newValue.map(Money.cents)
                cents = (c ?? 0) > 0 ? c : nil
            }
        )
    }

    var body: some View {
        LabeledContent(title) {
            TextField(title, value: value, format: .currency(code: Money.currencyCode))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(minHeight: 44)
        }
        .foregroundStyle(Theme.text)
    }
}

private struct PayBreakSection: View {
    @Binding var draft: PaySettings

    var body: some View {
        Section {
            Stepper(value: $draft.unpaidBreak, in: 0...120, step: 5) {
                Text("Unpaid break per shift: \(draft.unpaidBreak) min")
                    .foregroundStyle(Theme.text)
            }
            Picker("Week starts on", selection: $draft.weekStarts) {
                ForEach(PayText.weekdayChoices, id: \.value) { choice in
                    Text(choice.name).tag(choice.value)
                }
            }
        }
    }
}

private struct PayPeriodSection: View {
    @Binding var draft: PaySettings

    private var start: Binding<Date> {
        Binding<Date>(
            get: { (draft.periodStart ?? PaySettings.defaultPeriodAnchor).date() },
            set: { draft.periodStart = DayKey($0) }
        )
    }

    var body: some View {
        Section {
            Picker("Pay period", selection: $draft.period) {
                ForEach(PayPeriodKind.allCases) { kind in
                    Text(kind.label).tag(kind)
                }
            }
            DatePicker("Start of a current period", selection: start, displayedComponents: .date)
        }
    }
}

private struct PayOvertimeSection: View {
    @Binding var draft: PaySettings

    var body: some View {
        Section {
            Toggle("Overtime after 40 hours a week at 1.5x", isOn: $draft.overtime)
                .tint(Theme.accent)
        } footer: {
            Text(PayText.overtimeRuleLine)
        }
    }
}
