import SwiftUI
import UIKit

/// A choice of check (docs/NURSE-MAP.md §12), then two short pages: "About your work"
/// (prefilled from last time) and "How you've been feeling" (one question at a time).
/// The Quick check asks 5 work questions and 4 feelings items; the Full check asks everything.
struct BurnoutMapQuestionsView: View {
    /// The free snapshot starts on the Quick check.
    var isSnapshot = false
    /// "Take the Full check for the most accurate map": straight to the Full check's questions.
    var upgrade = false

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var profile: NurseProfile = .typical
    @State private var check: NurseMapCheck = .full
    @State private var stage: MapQuestionsStage = .choice
    @State private var loaded = false

    var body: some View {
        NavigationStack {
            MapQuestionsPages(stage: $stage, check: $check, profile: $profile,
                              prefill: prefill, finish: finish)
                .screenBackground()
                .navigationTitle(stage.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                }
        }
        .onAppear(perform: load)
    }

    /// The Full check starts from the answers of a Quick check taken before it.
    private var prefill: [Int?]? { check == .full ? model.lastQuickAnswers : nil }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let saved = model.nurseProfile { profile = saved }
        check = upgrade ? .full : NurseMapCheck.starting(last: model.lastMapCheck, isSnapshot: isSnapshot)
        // The free snapshot starts the Quick check at once; retakes and the map's entry points keep the choice
        // (docs/SHIFTBLOOM-FIRST-WEEK.md A.3).
        stage = upgrade || isSnapshot ? .work : .choice
    }

    private func finish(_ answers: [Int?], _ comparison: Int?) {
        model.saveNurseMap(profile: profile, answers: answers, comparison: comparison, check: check)
        dismiss()
    }
}

private enum MapQuestionsStage {
    case choice, work, feelings

    var title: String {
        switch self {
        case .choice: return "Burnout map"
        case .work: return "About your work"
        case .feelings: return "How you've been feeling"
        }
    }
}

private struct MapQuestionsPages: View {
    @Binding var stage: MapQuestionsStage
    @Binding var check: NurseMapCheck
    @Binding var profile: NurseProfile
    let prefill: [Int?]?
    let finish: ([Int?], Int?) -> Void

    var body: some View {
        switch stage {
        case .choice:
            CheckChoicePage(check: $check) { stage = .work }
        case .work:
            WorkProfileForm(profile: $profile, check: check, next: { stage = .feelings }, back: { stage = .choice })
        case .feelings:
            FeelingsPage(check: check, prefill: prefill, finish: finish) { stage = .work }
        }
    }
}

// MARK: - Quick check or Full check

private struct CheckChoicePage: View {
    @Binding var check: NurseMapCheck
    let next: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(NurseMapCheck.allCases, id: \.self) { option in
                    CheckOptionButton(check: option, isSelected: option == check) { check = option }
                }
                Button("Next", action: next)
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, 8)
            }
            .padding(20)
        }
    }
}

private struct CheckOptionButton: View {
    let check: NurseMapCheck
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 12) {
                CheckOptionText(check: check)
                Spacer(minLength: 8)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Theme.accent : Theme.secondaryText)
                    .accessibilityHidden(true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(isSelected ? Theme.accent : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct CheckOptionText: View {
    let check: NurseMapCheck

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(check.title)
                .font(.headline)
                .foregroundStyle(Theme.text)
            Text(check.line)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .multilineTextAlignment(.leading)
    }
}

// MARK: - About your work

private struct WorkProfileForm: View {
    @Binding var profile: NurseProfile
    let check: NurseMapCheck
    let next: () -> Void
    let back: () -> Void

    var body: some View {
        Form {
            Section {
                Text("A few facts about your work. Your answers stay on this phone.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            }
            AboutYouSection(profile: $profile)
            if check == .quick {
                QuickWorkplaceSection(setting: $profile.setting)
            } else {
                WorkplaceSection(profile: $profile)
                ShiftSection(profile: $profile)
            }
            WorkFormButtons(next: next, back: back)
        }
        .scrollContentBackground(.hidden)
    }
}

private struct WorkFormButtons: View {
    let next: () -> Void
    let back: () -> Void

    var body: some View {
        Section {
            VStack(spacing: 12) {
                Button("Next", action: next)
                    .buttonStyle(PrimaryButtonStyle())
                Button("Back", action: back)
                    .font(.headline)
                    .buttonStyle(.borderless)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
        }
    }
}

/// The Quick check's fifth work question: only where you work.
private struct QuickWorkplaceSection: View {
    @Binding var setting: NurseSetting

    var body: some View {
        Section {
            SettingPicker(setting: $setting)
        } header: {
            Text("Where you work")
        } footer: {
            Text("Other inpatient means a nursing home, rehab, hospice or inpatient mental health.")
        }
    }
}

private struct SettingPicker: View {
    @Binding var setting: NurseSetting

    var body: some View {
        Picker("Where you work", selection: $setting) {
            Text("Hospital").tag(NurseSetting.hospital)
            Text("Other inpatient").tag(NurseSetting.otherInpatient)
            Text("Outpatient or community").tag(NurseSetting.outpatient)
            Text("Not patient-facing").tag(NurseSetting.notPatientFacing)
        }
    }
}

private struct AboutYouSection: View {
    @Binding var profile: NurseProfile

    var body: some View {
        Section("About you") {
            Picker("Sex", selection: $profile.sex) {
                Text("Female").tag(NurseSex.female)
                Text("Male").tag(NurseSex.male)
                Text("Another way, or prefer not to say").tag(NurseSex.other)
            }
            Stepper(value: $profile.age, in: NurseProfile.ageRange) {
                Text("Age: \(profile.age)")
            }
            Stepper(value: $profile.yearsInNursing, in: NurseProfile.yearsRange) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Years in nursing: \(profile.yearsInNursing)")
                    Text("Since your first RN license")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            Stepper(value: $profile.hoursPerWeek, in: NurseProfile.hoursRange) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Hours a week: \(profile.hoursPerWeek)")
                    Text("Usual hours worked, including extra shifts")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
            }
        }
    }
}

private struct WorkplaceSection: View {
    @Binding var profile: NurseProfile

    var body: some View {
        Section {
            SettingPicker(setting: $profile.setting)
            Toggle("Most of my time is direct patient care", isOn: $profile.directCare)
            if profile.setting.asksPatientsPerNurse {
                PatientsPicker(patients: $profile.patientsPerNurse)
            }
        } header: {
            Text("Where you work")
        } footer: {
            Text("Other inpatient means a nursing home, rehab, hospice or inpatient mental health.")
        }
    }
}

private struct PatientsPicker: View {
    @Binding var patients: Int?

    private let choices: [Int] = Array(NurseProfile.patientsRange)

    var body: some View {
        Picker("Patients per nurse on a usual shift", selection: $patients) {
            Text("Not sure").tag(Int?.none)
            ForEach(choices, id: \.self) { n in
                Text(n == 12 ? "12 or more" : "\(n)").tag(Int?.some(n))
            }
        }
    }
}

private struct ShiftSection: View {
    @Binding var profile: NurseProfile

    var body: some View {
        Section("Your shifts") {
            Picker("Usual shift length", selection: $profile.shiftLength) {
                Text("8 hours or less").tag(ShiftLength?.some(.upTo8))
                Text("About 10 hours").tag(ShiftLength?.some(.about10))
                Text("12 hours or more").tag(ShiftLength?.some(.twelvePlus))
                Text("Not sure").tag(ShiftLength?.none)
            }
            Picker("Able to take breaks on shift", selection: $profile.breaks) {
                Text("Always or usually").tag(BreakAccess.alwaysUsually)
                Text("Sometimes").tag(BreakAccess.sometimes)
                Text("Rarely or never").tag(BreakAccess.rarelyNever)
                Text("Not sure").tag(BreakAccess.unknown)
            }
        }
    }
}

// MARK: - How you've been feeling

private struct FeelingsPage: View {
    let check: NurseMapCheck
    let finish: ([Int?], Int?) -> Void
    let back: () -> Void

    @State private var index = 0
    /// Eight slots: the 7 items (by their index), then the national comparison question.
    @State private var answers: [Int?]

    init(check: NurseMapCheck, prefill: [Int?]?, finish: @escaping ([Int?], Int?) -> Void,
         back: @escaping () -> Void) {
        self.check = check
        self.finish = finish
        self.back = back
        var start: [Int?] = Array(repeating: nil, count: 8)
        if let prefill, prefill.count == 7 {
            for i in 0..<7 { start[i] = prefill[i] }
        }
        _answers = State(initialValue: start)
    }

    private static let comparisonSlot = 7

    /// The slots asked, in order: the check's items, then (Full check) the comparison question.
    private var slots: [Int] { check.items + (check.asksComparison ? [Self.comparisonSlot] : []) }
    private var slot: Int { slots[index] }
    private var total: Int { slots.count }
    private var isComparison: Bool { slot == Self.comparisonSlot }
    private var isLast: Bool { index == total - 1 }

    private var question: String {
        isComparison ? NurseMap.comparisonQuestion : NurseMap.questions[slot]
    }

    private var choices: [String] {
        isComparison ? NurseMapModel.comparisonAnswers : NurseMap.answers(forQuestion: slot)
    }

    private var help: String? { isComparison ? nil : NurseMap.questionHelp[slot] }

    private var isComplete: Bool { check.items.allSatisfy { answers[$0] != nil } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                FeelingsHeader(index: index, total: total, isComparison: isComparison)
                Text(question)
                    .font(.title3.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if let help {
                    Text(help)
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                }
                AnswerList(choices: choices, selected: answers[slot]) { choose($0) }
                FeelingsNav(isLast: isLast, canFinish: isComplete, hasAnswer: answers[slot] != nil,
                            back: goBack, next: { index += 1 }, finish: submit)
            }
            .padding(20)
        }
        // The page moves on by itself after an answer: tell VoiceOver the content changed.
        .onChange(of: index) { _, _ in
            UIAccessibility.post(notification: .screenChanged, argument: nil)
        }
    }

    private func choose(_ choice: Int) {
        answers[slot] = choice
        if !isLast { index += 1 }
    }

    private func goBack() {
        if index == 0 { back() } else { index -= 1 }
    }

    private func submit() {
        guard isComplete else { return }
        let scored: [Int?] = (0..<7).map { check.items.contains($0) ? answers[$0] : nil }
        finish(scored, check.asksComparison ? answers[Self.comparisonSlot] : nil)
    }
}

private struct FeelingsHeader: View {
    let index: Int
    let total: Int
    let isComparison: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Question \(index + 1) of \(total)")
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
            ProgressView(value: Double(index + 1), total: Double(total))
                .tint(Theme.accent)
            if isComparison {
                Text("One more, to compare with nurses nationally. It isn't part of your score.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
    }
}

private struct AnswerList: View {
    let choices: [String]
    let selected: Int?
    let choose: (Int) -> Void

    var body: some View {
        VStack(spacing: 10) {
            ForEach(Array(choices.enumerated()), id: \.offset) { i, label in
                AnswerButton(label: label, isSelected: selected == i) { choose(i) }
            }
        }
    }
}

private struct AnswerButton: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(label)
                    .multilineTextAlignment(.leading)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Theme.accent)
                        .accessibilityHidden(true)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isSelected ? Theme.accent : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct FeelingsNav: View {
    let isLast: Bool
    let canFinish: Bool
    let hasAnswer: Bool
    let back: () -> Void
    let next: () -> Void
    let finish: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            if isLast {
                Button("See my map", action: finish)
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(!canFinish)
            } else if hasAnswer {
                Button("Next", action: next)
                    .buttonStyle(PrimaryButtonStyle())
            }
            Button("Back", action: back)
                .font(.headline)
                .frame(minHeight: 44)
        }
        .padding(.top, 8)
    }
}
