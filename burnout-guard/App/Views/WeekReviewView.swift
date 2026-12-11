import SwiftUI

extension WeekReview {
    var rangeText: String {
        let style = Date.FormatStyle.dateTime.month(.abbreviated).day()
        return "\(firstDay.date().formatted(style)) to \(lastDay.date().formatted(style))"
    }

    var headlineText: String {
        switch headline {
        case .noCheckIns: return "No check-ins this week yet."
        case .firstWeek: return "Your first week of check-ins."
        case .lighter: return "A lighter week than the one before."
        case .similar: return "Much like the week before."
        case .heavier: return "A heavier week than the one before."
        }
    }

    var focusText: String {
        switch focus {
        case .checkIn: return "Check in on a few mornings so next week has something to show."
        case .downtime: return "Plan one evening with work properly switched off."
        case .sleep: return "Protect a wind-down time before bed on a few nights."
        case .lunch: return AppInfo.isNurse ? "Take a real meal break on two more shifts."
                                            : "Take a real lunch break on two more days."
        case .keepGoing: return "Keep doing what's working, and notice what that is."
        }
    }
}

/// The card at the top of Trends.
struct WeekReviewCard: View {
    let review: WeekReview

    var body: some View {
        NavigationLink {
            WeekReviewView(review: review)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your week in review")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(review.rangeText)
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                    Text(review.headlineText)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                    .accessibilityHidden(true)
            }
            .card()
        }
        .buttonStyle(.plain)
    }
}

struct WeekReviewView: View {
    let review: WeekReview

    private func oneDecimal(_ value: Double?) -> String? {
        value.map { $0.formatted(.number.precision(.fractionLength(1))) }
    }

    private func weekday(_ day: DayKey) -> String {
        day.date().formatted(.dateTime.weekday(.wide))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                NurseIllustration(kind: .breakTime, maxHeight: 160)

                VStack(alignment: .leading, spacing: 4) {
                    Text(review.rangeText)
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                    Text(review.headlineText)
                        .font(.title3.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Check-ins: \(review.checkIns) of 7")
                    if AppInfo.isNurse && review.shiftsWorked > 0 {
                        Text("Shifts worked: \(review.shiftsWorked) (nights: \(review.nightShifts), 12 hours or more: \(review.longShifts))")
                        Text("Stayed late: \(review.stayedLateShifts) of \(review.shiftsWorked) shifts")
                    }
                    if let strain = review.averageStrain {
                        Text(WeekReviewText.average(strain, previous: review.previousAverageStrain))
                    }
                    if let s = oneDecimal(review.averageSleep), let e = oneDecimal(review.averageEnergy),
                       let m = oneDecimal(review.averageMood) {
                        Text("Sleep \(s) · Energy \(e) · Mood \(m) (out of 5)")
                    }
                    if review.checkIns > 0 {
                        Text("Days with real downtime: \(review.downtimeDays) of \(review.checkIns)")
                    }
                    if review.lunchAnswered > 0 {
                        Text(AppInfo.isNurse
                             ? "Meal breaks: \(review.lunchBreakDays) of \(review.lunchAnswered) shifts answered"
                             : "Lunch breaks: \(review.lunchBreakDays) of \(review.lunchAnswered) days answered")
                    }
                    Text("Breathing sessions: \(review.breathingSessions)")
                    if let lightest = review.lightestDay {
                        Text("Lightest day: \(weekday(lightest))")
                    }
                    if let heaviest = review.heaviestDay {
                        Text("Toughest day: \(weekday(heaviest))")
                    }
                }
                .font(.subheadline)
                .card()

                VStack(alignment: .leading, spacing: 8) {
                    Text("One thing for next week")
                        .font(.headline)
                    Text(review.focusText)
                }
                .card()

                WellnessDisclaimer()
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle("Your week in review")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The week's average check-in score. Shiftbloom calls it "day score" (docs/SHIFTBLOOM-FIRST-WEEK.md C.8).
enum WeekReviewText {
    static func average(_ strain: Double, previous: Double?) -> String {
        if AppInfo.isNurse {
            return FirstWeek.weekAverage(whole(strain), previous: previous.map(whole))
        }
        guard let previous else { return "Average strain: \(whole(strain))" }
        return "Average strain: \(whole(strain)) (the week before: \(whole(previous)))"
    }
}
