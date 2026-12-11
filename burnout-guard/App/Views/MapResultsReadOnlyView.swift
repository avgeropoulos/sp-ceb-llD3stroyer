import SwiftUI

// The burnout map results without a plan, read-only (docs/SHIFTBLOOM-TRUST.md SB-04), Shiftbloom only.
// Opened from the burnout map row in "Your Shiftbloom" > Your history, instead of a paywall: each saved
// result, newest first, as its level card with the dated score and the history line (SB-02a). The map's
// tools (the plan, Where you could be, a new check) are part of a plan: one "See plans" row.

struct MapResultsReadOnlyView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let entries: [NurseMapHistoryEntry] = NurseMap.resultHistory(model.nurseMapResults)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if entries.isEmpty {
                    Text("Where am I on the burnout map?")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                }
                ForEach(entries) { entry in
                    SavedMapResultCard(entry: entry)
                }
                ReadOnlyPlansRow()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
                WellnessDisclaimer()
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle("Burnout map")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// One saved result: the level, why it is above the score's own band when it is, the level's message,
/// the dated score with its history line, and the score band sentence.
private struct SavedMapResultCard: View {
    let entry: NurseMapHistoryEntry

    private var result: NurseMapResult { entry.result }
    private var heading: String { "Level \(result.level.rawValue): \(result.level.name)" }

    private var levelNote: String? {
        NurseMap.levelNoteLine(NurseMap.levelNote(score: result.cbiScore, percentile: result.percentile))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SavedMapResultHeading(level: result.level, heading: heading)
            if let levelNote {
                Text(levelNote)
                    .font(.subheadline)
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
            SavedMapScoreLines(lines: NurseMap.scoreLines(latest: result, previous: entry.previous))
            Text(result.level.message)
                .fixedSize(horizontal: false, vertical: true)
            Text(NurseMap.scoreBandSentence(result.cbiScore))
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

private struct SavedMapResultHeading: View {
    let level: NurseMapLevel
    let heading: String

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(level.color)
                .frame(width: 14, height: 14)
                .accessibilityHidden(true)
            Text(heading)
                .font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
        }
    }
}

/// "Your score: 54 (Full check, Nov 28)." and, when the one before differs, "It was 56 on your Quick check on Nov 20."
private struct SavedMapScoreLines: View {
    let lines: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(lines, id: \.self) { line in
                Text(line)
                    .font(.subheadline)
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
