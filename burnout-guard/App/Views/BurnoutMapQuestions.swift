import SwiftUI

/// Two short pages: "About your work" (prefilled from last time) and
/// "How you've been feeling" (seven questions one at a time, then the national one).
struct BurnoutMapQuestionsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var profile: NurseProfile = .typical
    @State private var onFeelings = false
    @State private var loaded = false

    private var title: String { onFeelings ? "How you've been feeling" : "About your work" }

    var body: some View {
        NavigationStack {
            Group {
                if onFeelings {
                    FeelingsPage { answers, comparison in
                        model.saveNurseMap(profile: profile, answers: answers, comparison: comparison)
                        dismiss()
                    } back: {
                        onFeelings = false
                    }
                } else {
                    WorkProfileForm(profile: $profile) { onFeelings = true }
                }
            }
            .screenBackground()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            if let saved = model.nurseProfile { profile = saved }
        }
    }
}

// MARK: - About your work

private struct WorkProfileForm: View {
    @Binding var profile: NurseProfile
    let next: () -> Void

    var body: some View {
        Form {
            Section {
                Text("A few facts about your work. Your answers stay on this phone.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            AboutYouSection(profile: $profile)
            WorkplaceSection(profile: $profile)
            ShiftSection(profile: $profile)
            Section {
                Button("Next", action: next)
                    .buttonStyle(PrimaryButtonStyle())
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            }
        }
        .scrollContentBackground(.hidden)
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
                    Text("Since your first RN licence")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Stepper(value: $profile.hoursPerWeek, in: NurseProfile.hoursRange) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Hours a week: \(profile.hoursPerWeek)")
                    Text("Usual hours worked, including extra shifts")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

private struct WorkplaceSection: View {
    @Binding var profile: NurseProfile

    var body: some View {
        Section {
            Picker("Where you work", selection: $profile.setting) {
                Text("Hospital").tag(NurseSetting.hospital)
                Text("Other inpatient").tag(NurseSetting.otherInpatient)
                Text("Outpatient or community").tag(NurseSetting.outpatient)
                Text("Not patient-facing").tag(NurseSetting.notPatientFacing)
            }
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
    let finish: ([Int], Int?) -> Void
    let back: () -> Void

    @State private var index = 0
    @State private var answers: [Int?] = Array(repeating: nil, count: 8)

    private var total: Int { NurseMap.questions.count + 1 }
    private var isComparison: Bool { index == NurseMap.questions.count }

    private var question: String {
        isComparison ? NurseMap.comparisonQuestion : NurseMap.questions[index]
    }

    private var choices: [String] {
        isComparison ? NurseMapModel.comparisonAnswers : NurseMap.answers(forQuestion: index)
    }

    private var help: String? { isComparison ? nil : NurseMap.questionHelp[index] }

    private var isComplete: Bool { answers.prefix(7).allSatisfy { $0 != nil } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Question \(index + 1) of \(total)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ProgressView(value: Double(index + 1), total: Double(total))
                    .tint(Theme.accent)
                if isComparison {
                    Text("One more, to compare with nurses nationally. It isn't part of your score.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Text(question)
                    .font(.title3.weight(.semibold))
                if let help {
                    Text(help)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                AnswerList(choices: choices, selected: answers[index]) { choose($0) }
                FeelingsNav(index: index, isComparison: isComparison, canFinish: isComplete,
                            hasAnswer: answers[index] != nil,
                            back: goBack, next: { index += 1 }, finish: submit)
            }
            .padding(20)
        }
    }

    private func choose(_ choice: Int) {
        answers[index] = choice
        if index < total - 1 { index += 1 }
    }

    private func goBack() {
        if index == 0 { back() } else { index -= 1 }
    }

    private func submit() {
        let scored: [Int] = answers.prefix(7).compactMap { $0 }
        guard scored.count == 7 else { return }
        finish(scored, answers[7])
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
    let index: Int
    let isComparison: Bool
    let canFinish: Bool
    let hasAnswer: Bool
    let back: () -> Void
    let next: () -> Void
    let finish: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            if isComparison {
                Button("See my map", action: finish)
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(!canFinish)
            } else if hasAnswer {
                Button("Next", action: next)
                    .buttonStyle(PrimaryButtonStyle())
            }
            Button("Back", action: back)
                .font(.headline)
        }
        .padding(.top, 8)
    }
}
