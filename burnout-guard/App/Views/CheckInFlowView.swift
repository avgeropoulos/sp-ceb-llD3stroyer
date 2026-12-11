import SwiftUI

/// The morning questions, one per screen: five in Burnout Guard, six in Shiftbloom.
struct CheckInFlowView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    /// The free first check-in before the paywall: in Shiftbloom, saving it starts the free look at the tabs.
    private let isFirstFree: Bool

    @State private var step = 0
    @State private var sleep: Int?
    @State private var energy: Int?
    @State private var mood: Int?
    @State private var signals: Set<BodySignal> = []
    @State private var downtime: Bool?
    /// 0 = yes, 1 = no, 2 = didn't work yesterday (stored as not answered).
    @State private var lunchChoice: Int?
    // Nurse edition: yesterday's shift.
    @State private var shift: ShiftType?
    @State private var shiftLength: ShiftLength?
    @State private var mealBreak: Bool?
    @State private var stayedLate: Bool?

    private var stepCount: Int { AppInfo.isNurse ? 6 : 5 }

    init(isFirstFree: Bool = false) {
        self.isFirstFree = isFirstFree
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 24) {
                ProgressView(value: Double(step + 1), total: Double(stepCount))
                    .accessibilityLabel("Question \(step + 1) of \(stepCount)")

                Group {
                    switch step {
                    case 0:
                        ScaleQuestion(title: "How did you sleep?", value: $sleep,
                                      labels: ["Very poorly", "Poorly", "Okay", "Well", "Very well"])
                    case 1:
                        ScaleQuestion(title: "How is your energy this morning?", value: $energy,
                                      labels: ["Drained", "Low", "Okay", "Good", "Full"])
                    case 2:
                        ScaleQuestion(title: "How is your mood?", value: $mood,
                                      labels: ["Very low", "Low", "Okay", "Good", "Great"])
                    case 3:
                        signalsQuestion
                    case 4 where AppInfo.isNurse:
                        shiftQuestion
                    default:
                        downtimeQuestion
                    }
                }
                .frame(maxHeight: .infinity, alignment: .top)

                Button(step == stepCount - 1 ? "Save check-in" : "Next") { advance() }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(!canAdvance)
            }
            .padding(24)
            .screenBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(step == 0 ? "Cancel" : "Back") {
                        if step == 0 { dismiss() } else { withAnimation { step -= 1 } }
                    }
                }
            }
        }
        .onAppear(perform: prefill)
    }

    private var signalsQuestion: some View {
        // Scrolls so every option stays reachable at large text sizes.
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Anything you notice in your body?")
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Text("Select any that apply, or none. This is a note for yourself, not a symptom check.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                ForEach(BodySignal.allCases, id: \.self) { signal in
                    OptionRow(title: signal.label, isSelected: signals.contains(signal)) {
                        if signals.contains(signal) { signals.remove(signal) } else { signals.insert(signal) }
                    }
                }
            }
        }
    }

    private var downtimeQuestion: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Yesterday's recovery")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.secondaryText)
                Text("Did you get real downtime yesterday?")
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Text("Time that felt like your own, with work properly switched off.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                OptionRow(title: "Yes", isSelected: downtime == true) { downtime = true }
                OptionRow(title: "Not really", isSelected: downtime == false) { downtime = false }

                if !AppInfo.isNurse {
                    lunchQuestion
                } else if HardShift.showsCheckInLink(mood: mood) {
                    // Nurse app (docs/NURSE-TOOLS.md part 3): the lowest mood answer.
                    HardShiftCheckInLink()
                }
            }
        }
    }

    @ViewBuilder
    private var lunchQuestion: some View {
                Text("And a real lunch break, away from work?")
                    .font(.headline)
                    .padding(.top, 10)
                Text("Optional. It helps the What if tool learn from your own days.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                OptionRow(title: "Yes", isSelected: lunchChoice == 0) { lunchChoice = lunchChoice == 0 ? nil : 0 }
                OptionRow(title: "No", isSelected: lunchChoice == 1) { lunchChoice = lunchChoice == 1 ? nil : 1 }
                OptionRow(title: "Didn't work yesterday", isSelected: lunchChoice == 2) { lunchChoice = lunchChoice == 2 ? nil : 2 }
    }

    /// Nurse edition, step 5.
    private var shiftQuestion: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Yesterday's shift")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.secondaryText)
                Text("Did you work a shift yesterday?")
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                ForEach([(ShiftType.off, "Day off"), (.day, "Day shift"), (.evening, "Evening shift"), (.night, "Night shift")],
                        id: \.0) { value, label in
                    OptionRow(title: label, isSelected: shift == value) {
                        shift = value
                        if value == .off {
                            shiftLength = nil
                            mealBreak = nil
                            stayedLate = nil
                        }
                    }
                }
                if let shift, shift != .off {
                    Text("How long was it?")
                        .font(.headline)
                        .padding(.top, 10)
                    Text("Optional. They help the app notice runs of long shifts and missed breaks.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                    ForEach([(ShiftLength.upTo8, "8 hours or less"), (.about10, "About 10 hours"), (.twelvePlus, "12 hours or more")],
                            id: \.0) { value, label in
                        OptionRow(title: label, isSelected: shiftLength == value) {
                            shiftLength = shiftLength == value ? nil : value
                        }
                    }
                    Text("Did you get a real meal break?")
                        .font(.headline)
                        .padding(.top, 10)
                    OptionRow(title: "Yes", isSelected: mealBreak == true) { mealBreak = mealBreak == true ? nil : true }
                    OptionRow(title: "No", isSelected: mealBreak == false) { mealBreak = mealBreak == false ? nil : false }
                    Text("Did you stay late?")
                        .font(.headline)
                        .padding(.top, 10)
                    OptionRow(title: "Yes", isSelected: stayedLate == true) { stayedLate = stayedLate == true ? nil : true }
                    OptionRow(title: "No", isSelected: stayedLate == false) { stayedLate = stayedLate == false ? nil : false }
                }
            }
        }
    }

    private var canAdvance: Bool {
        switch step {
        case 0: return sleep != nil
        case 1: return energy != nil
        case 2: return mood != nil
        case 3: return true
        case 4 where AppInfo.isNurse: return shift != nil
        default: return downtime != nil
        }
    }

    private func advance() {
        if step < stepCount - 1 {
            withAnimation { step += 1 }
        } else if let sleep, let energy, let mood, let downtime {
            if isFirstFree { model.startFreeLook() }
            if AppInfo.isNurse {
                let worked = shift != nil && shift != .off
                model.saveCheckIn(sleep: sleep, energy: energy, mood: mood, bodySignals: signals,
                                  hadDowntime: downtime, tookLunchBreak: worked ? mealBreak : nil,
                                  shift: shift, shiftLength: worked ? shiftLength : nil,
                                  stayedLate: worked ? stayedLate : nil)
            } else {
                let lunch: Bool? = lunchChoice == 0 ? true : (lunchChoice == 1 ? false : nil)
                model.saveCheckIn(sleep: sleep, energy: energy, mood: mood, bodySignals: signals,
                                  hadDowntime: downtime, tookLunchBreak: lunch)
            }
            dismiss()
        }
    }

    /// When editing today's check-in, start from the saved answers.
    private func prefill() {
        guard sleep == nil else { return }
        guard let existing = model.todaysCheckIn else {
            // Nurse edition: yesterday's shift from My shifts (Day, Evening or Night), if any, and its length band
            // from the roster times (docs/SHIFTBLOOM-FIRST-WEEK.md B.7).
            if AppInfo.isNurse && shift == nil {
                shift = model.scheduledShiftYesterday
                shiftLength = model.scheduledShiftLengthYesterday
            }
            return
        }
        sleep = existing.sleep
        energy = existing.energy
        mood = existing.mood
        signals = existing.bodySignals
        downtime = existing.hadDowntime
        lunchChoice = existing.tookLunchBreak.map { $0 ? 0 : 1 }
        shift = existing.shift
        shiftLength = existing.shiftLength
        mealBreak = existing.tookLunchBreak
        stayedLate = existing.stayedLate
    }
}

private struct ScaleQuestion: View {
    let title: String
    @Binding var value: Int?
    let labels: [String]

    var body: some View {
        // Scrolls so all five answers stay reachable at large text sizes.
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(title)
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                ForEach(Array(labels.enumerated()).reversed(), id: \.offset) { index, label in
                    OptionRow(title: label, isSelected: value == index + 1) { value = index + 1 }
                }
            }
        }
    }
}

private struct OptionRow: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .multilineTextAlignment(.leading)
                Spacer()
                // The selected trait says this; the symbol's own name would only add noise.
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? Theme.accent : Theme.secondaryText)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(isSelected ? Theme.accent : Color.clear, lineWidth: 1.5)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
