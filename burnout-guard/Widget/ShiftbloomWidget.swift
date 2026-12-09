import SwiftUI
import UIKit
import WidgetKit

// Shiftbloom's "Next shift" widget (docs/SHIFTBLOOM-POLISH.md part 2), embedded only in the
// nurse app. It reads the small file the app writes to the shared App Group container and
// opens the app on the Sleep tab when tapped. Bodies are kept small for the type checker.

@main
struct ShiftbloomWidgetBundle: WidgetBundle {
    var body: some Widget {
        NextShiftWidget()
    }
}

struct NextShiftWidget: Widget {
    let kind: String = "NextShiftWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: NextShiftProvider()) { entry in
            NextShiftEntryView(entry: entry)
        }
        .configurationDisplayName("Next shift")
        .description("Your next shift, when to sleep and your last caffeine.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

// MARK: - Timeline

struct NextShiftEntry: TimelineEntry {
    let date: Date
    let shift: WidgetShift?
}

struct NextShiftProvider: TimelineProvider {
    func placeholder(in context: Context) -> NextShiftEntry {
        NextShiftEntry(date: Date(), shift: Self.sample(now: Date()))
    }

    func getSnapshot(in context: Context, completion: @escaping (NextShiftEntry) -> Void) {
        let now = Date()
        let shift: WidgetShift? = NextShiftWidgetFile.load().next(at: now)
        // The widget gallery shows an example when there is nothing planned yet.
        completion(NextShiftEntry(date: now, shift: shift ?? (context.isPreview ? Self.sample(now: now) : nil)))
    }

    /// One entry now and one at the next shift's start, when the next shift moves on.
    func getTimeline(in context: Context, completion: @escaping (Timeline<NextShiftEntry>) -> Void) {
        let now = Date()
        let file: NextShiftWidgetFile = NextShiftWidgetFile.load()
        var entries: [NextShiftEntry] = [NextShiftEntry(date: now, shift: file.next(at: now))]
        if let next = file.next(at: now) {
            entries.append(NextShiftEntry(date: next.start, shift: file.next(at: next.start)))
        }
        completion(Timeline(entries: entries, policy: .after(file.reloadDate(after: now))))
    }

    /// A night shift tomorrow at 7:00 PM, for the gallery and the placeholder.
    static func sample(now: Date) -> WidgetShift {
        let calendar = Calendar.current
        let tomorrow: Date = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now
        func at(_ hour: Int, days: Int = 0) -> Date {
            let day: Date = calendar.date(byAdding: .day, value: days, to: tomorrow) ?? tomorrow
            return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
        }
        return WidgetShift(kind: "night", start: at(19), sleepStart: at(8, days: 1), sleepEnd: at(15, days: 1),
                           lastCaffeine: at(2, days: 1))
    }
}

// MARK: - Colours

/// The Sleep tab's tint and ink and the nurse app's text colours, light and dark (App/Theme.swift).
enum WidgetColors {
    static let tint = hex(0xE8E5F6, 0x262340)
    static let ink = hex(0x54458F, 0xC3B8F2)
    static let text = hex(0x2B1F27, 0xF7EFF3)
    static let secondary = hex(0x6E5C67, 0xC5B4BE)

    private static func hex(_ light: Int, _ dark: Int) -> Color {
        Color(uiColor: UIColor { traits in
            let v: Int = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
                           blue: CGFloat(v & 0xFF) / 255, alpha: 1)
        })
    }
}

// MARK: - Views

struct NextShiftEntryView: View {
    let entry: NextShiftEntry
    @Environment(\.widgetFamily) private var family

    private var text: NextShiftText { NextShiftText(entry.shift) }

    var body: some View {
        content
            .fontDesign(.rounded)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .containerBackground(for: .widget) { background }
            .widgetURL(URL(string: "shiftbloom://sleep"))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text.accessibilityLabel)
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryRectangular:
            NextShiftLockScreenView(text: text)
        case .systemMedium:
            NextShiftHomeView(text: text, lineCount: 2)
        default:
            NextShiftHomeView(text: text, lineCount: 1)
        }
    }

    @ViewBuilder
    private var background: some View {
        if family == .accessoryRectangular {
            Color.clear
        } else {
            WidgetColors.tint
        }
    }
}

/// Small and medium: "Next shift" in the Sleep ink, the shift large, then the sleep line
/// (and on the medium size the last caffeine line).
private struct NextShiftHomeView: View {
    let text: NextShiftText
    let lineCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if !text.isEmpty {
                Text(text.title)
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(WidgetColors.ink)
                    .lineLimit(1)
            }
            Text(text.headline)
                .font(.headline.weight(.bold))
                .foregroundStyle(text.isEmpty ? WidgetColors.ink : WidgetColors.text)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            NextShiftLines(lines: Array(text.lines.prefix(lineCount)))
        }
    }
}

private struct NextShiftLines: View {
    let lines: [String]

    var body: some View {
        ForEach(lines, id: \.self) { line in
            Text(line)
                .font(.footnote)
                .foregroundStyle(WidgetColors.secondary)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
    }
}

/// The lock screen: the shift and the sleep line, in the system's lock screen style.
private struct NextShiftLockScreenView: View {
    let text: NextShiftText

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(text.headline)
                .font(.headline)
                .widgetAccentable()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(text.lines.first ?? "")
                .font(.caption)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
    }
}
