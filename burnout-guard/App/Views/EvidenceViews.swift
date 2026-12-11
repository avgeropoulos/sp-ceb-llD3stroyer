import SwiftUI

/// Navigation value that opens one Sources entry.
struct EvidenceLink: Hashable {
    let id: String
}

/// One research finding as a tappable row: plain wording plus its short source.
struct EvidenceRow: View {
    let entry: EvidenceEntry

    var body: some View {
        NavigationLink(value: EvidenceLink(id: entry.id)) {
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.wording)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                Text(entry.shortSource)
                    .font(.caption)
                    .foregroundStyle(Theme.accent)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}

private func checkedDate() -> String {
    guard let day = DayKey(string: EvidenceLibrary.checkedOn) else { return EvidenceLibrary.checkedOn }
    return day.date().formatted(date: .long, time: .omitted)
}

struct SourcesView: View {
    var body: some View {
        List {
            Section {
                Text("Every number in this app comes from a published source that was read and checked. Last checked \(checkedDate()).")
                    .font(.subheadline)
            }
            ForEach(EvidenceTopic.allCases, id: \.self) { topic in
                let entries = EvidenceLibrary.all.filter { $0.topic == topic }
                if !entries.isEmpty {
                    Section(topic.heading) {
                        ForEach(entries) { entry in
                            NavigationLink(value: EvidenceLink(id: entry.id)) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(entry.wording).font(.subheadline)
                                    Text(entry.shortSource).font(.caption).foregroundStyle(Theme.secondaryText)
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Sources")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct SourceDetailView: View {
    let entryID: String

    var body: some View {
        ScrollView {
            if let entry = EvidenceLibrary.entry(entryID) {
                VStack(alignment: .leading, spacing: 14) {
                    Text(entry.wording)
                        .font(.title3)
                    Text(entry.figure)
                        .font(.headline)
                        .foregroundStyle(Theme.accent)
                    Text("Who was studied: \(entry.studied)")
                    Text("Type of study: \(entry.design)")
                    Text(entry.citation)
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                    if let url = URL(string: entry.url) {
                        Link("Open the source", destination: url)
                    }
                    Text("Read in: \(entry.source).")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                }
                .padding(20)
            }
        }
        .screenBackground()
        .navigationTitle("Source")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct CareersView: View {
    @Environment(AppModel.self) private var model
    @State private var field: String = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("These are findings about groups of people in published studies. They are not a forecast for you.")
                    .font(.subheadline)
                if !AppInfo.isNurse {
                    Picker("Field", selection: $field) {
                        ForEach(ProfessionalField.allCases, id: \.rawValue) { Text($0.rawValue).tag($0.rawValue) }
                    }
                    .pickerStyle(.menu)
                }
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(EvidenceLibrary.forField(field, tag: "career")) { EvidenceRow(entry: $0) }
                }
                .card()
                WellnessDisclaimer()
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle("Careers and burnout")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if AppInfo.isNurse {
                field = ProfessionalField.nursing.rawValue
            } else if field.isEmpty {
                field = model.professionalField.isEmpty ? ProfessionalField.medicine.rawValue : model.professionalField
            }
        }
    }
}

/// "By the numbers" in the Library: context findings grouped by topic.
struct ByTheNumbersSection: View {
    var body: some View {
        ForEach(EvidenceTopic.allCases.filter { $0 != .careers }, id: \.self) { topic in
            let entries = EvidenceLibrary.tagged("context").filter { $0.topic == topic }
            if !entries.isEmpty {
                Section(topic.heading) {
                    if topic == .shifts && AppInfo.isNurse {
                        // Shiftbloom: the shift sleep planner (docs/NURSE-HOOK.md part 3).
                        ShiftSleepLibraryRow()
                            .listRowBackground(Theme.card)
                    }
                    ForEach(entries) { entry in
                        NavigationLink(value: EvidenceLink(id: entry.id)) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(entry.wording).font(.subheadline)
                                Text(entry.shortSource).font(.caption).foregroundStyle(Theme.secondaryText)
                            }
                            .padding(.vertical, 2)
                        }
                        .listRowBackground(Theme.card)
                    }
                }
            }
        }
    }
}

extension EvidenceTopic {
    var heading: String {
        switch self {
        case .definition: return "What burnout is"
        case .prevalence: return "How common it is"
        case .shifts: return "Shifts and staffing"
        case .sleep: return "Sleep"
        case .breaks: return "Breaks"
        case .recovery: return "Time off and recovery"
        case .helps: return "What helps"
        case .careers: return "Careers"
        }
    }
}
