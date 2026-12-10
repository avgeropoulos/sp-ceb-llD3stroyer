import SwiftUI
import UIKit

// Shiftbloom: share your progress as a card image, and invite a nurse friend
// (docs/SHIFTBLOOM-GROWTH.md parts 2 and 3). Nothing is shared until the user taps Share, and the
// card never shows health data: only the plant, the level, the streak, care points and the number
// of milestones. The wording comes from ShiftbloomGrowth in BurnoutGuardCore/ShiftbloomGrowth.swift.
// Bodies are kept small so the type checker stays fast.

// MARK: - The card

/// What the card shows, and nothing else.
struct ShareCardData {
    let level: Int
    let levelName: String
    let chips: [ShareCardChip]

    init(progress: CareProgress, milestones: Int) {
        level = progress.level
        levelName = progress.levelName
        chips = ShiftbloomGrowth.cardChips(streak: progress.streak, total: progress.total, milestones: milestones)
    }
}

/// The 1080 x 1350 card, always in the light palette: the page colour around a panel with a
/// soft gradient from the Today tint to the My plan tint and corners of 64.
struct ShareCardView: View {
    let data: ShareCardData

    var body: some View {
        ZStack {
            Theme.background
            ShareCardPanel(data: data)
                .padding(36)
        }
        .frame(width: ShiftbloomGrowth.cardWidth, height: ShiftbloomGrowth.cardHeight)
        .environment(\.colorScheme, .light)
    }
}

private struct ShareCardPanel: View {
    let data: ShareCardData

    private var gradient: LinearGradient {
        LinearGradient(colors: [Theme.tint(.today), Theme.tint(.plan)], startPoint: .top, endPoint: .bottom)
    }

    var body: some View {
        VStack(spacing: 0) {
            ShareCardPlant(level: data.level)
                .padding(.top, 56)
            ShareCardLevel(name: data.levelName, level: data.level)
            Spacer(minLength: 24)
            ShareCardChips(chips: data.chips)
            Spacer(minLength: 24)
            ShareCardWordmark()
                .padding(.bottom, 60)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(gradient, in: RoundedRectangle(cornerRadius: ShiftbloomGrowth.cardCornerRadius, style: .continuous))
    }
}

/// The existing procedural plant at the user's level, about 520 high, on a soft halo.
private struct ShareCardPlant: View {
    let level: Int

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.45))
                .frame(width: 560, height: 560)
            CarePlant(growth: Double(level))
                .frame(width: ShiftbloomGrowth.cardPlantHeight, height: ShiftbloomGrowth.cardPlantHeight)
        }
    }
}

/// "Blooming" in large bold type, "Stage 6" under it.
private struct ShareCardLevel: View {
    let name: String
    let level: Int

    var body: some View {
        VStack(spacing: 4) {
            Text(name)
                .font(.system(size: 104, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(ShiftbloomGrowth.cardLevelLine(level))
                .font(.system(size: 44, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.secondaryText)
        }
        .padding(.horizontal, 48)
    }
}

/// Up to 3 chips on one row, or two rows when they don't fit.
private struct ShareCardChips: View {
    let chips: [ShareCardChip]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            ShareCardChipRow(chips: chips)
            VStack(spacing: 16) {
                ShareCardChipRow(chips: Array(chips.prefix(2)))
                if chips.count > 2 {
                    ShareCardChipRow(chips: Array(chips.dropFirst(2)))
                }
            }
        }
        .padding(.horizontal, 40)
    }
}

private struct ShareCardChipRow: View {
    let chips: [ShareCardChip]

    var body: some View {
        HStack(spacing: 16) {
            ForEach(chips, id: \.kind) { chip in
                ShareCardChipView(chip: chip)
            }
        }
        .fixedSize()
    }
}

private struct ShareCardChipView: View {
    let chip: ShareCardChip

    var body: some View {
        HStack(spacing: 12) {
            if chip.kind == .streak {
                Image(systemName: "flame.fill")
                    .foregroundStyle(Theme.ink(.today))
            }
            Text(chip.text)
                .foregroundStyle(Theme.text)
        }
        .font(.system(size: 34, weight: .semibold, design: .rounded))
        .padding(.horizontal, 28)
        .padding(.vertical, 18)
        .background(Theme.card, in: Capsule())
    }
}

/// "Shiftbloom" in the My plan ink, "Burnout care for nurses" under it.
private struct ShareCardWordmark: View {
    var body: some View {
        VStack(spacing: 6) {
            Text(ShiftbloomGrowth.cardWordmark)
                .font(.system(size: 72, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink(.plan))
            Text(ShiftbloomGrowth.cardTagline)
                .font(.system(size: 36, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.secondaryText)
        }
    }
}

// MARK: - Rendering and the share sheet

@MainActor
enum ProgressShare {
    /// Renders the card at 1080 x 1350, 1x, into a PNG file in the temporary folder.
    static func cardFile(_ data: ShareCardData) -> URL? {
        let renderer = ImageRenderer(content: ShareCardView(data: data))
        renderer.proposedSize = ProposedViewSize(width: ShiftbloomGrowth.cardWidth, height: ShiftbloomGrowth.cardHeight)
        renderer.scale = 1
        renderer.isOpaque = true
        guard let png = renderer.uiImage?.pngData() else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(ShiftbloomGrowth.cardFileName)
        do {
            try png.write(to: url, options: .atomic)
        } catch {
            return nil
        }
        return url
    }

    /// The card and "Growing with Shiftbloom {link}" in the system share sheet, shown above
    /// everything else in `window`. `done` runs when the sheet closes.
    static func share(progress: CareProgress, milestones: Int, in window: UIWindow?, done: (() -> Void)? = nil) {
        var items: [Any] = [ShiftbloomGrowth.shareText(link: AppLinks.share)]
        if let url = cardFile(ShareCardData(progress: progress, milestones: milestones)) {
            items.insert(url, at: 0)
        }
        SharePresenter.present(items, in: window, done: done)
    }
}

@MainActor
enum SharePresenter {
    /// Presents the share sheet from the top-most controller of `window`'s root.
    static func present(_ items: [Any], in window: UIWindow?, done: (() -> Void)? = nil) {
        guard var top = window?.rootViewController else {
            done?()
            return
        }
        while let next = top.presentedViewController, !next.isBeingDismissed { top = next }
        let sheet = UIActivityViewController(activityItems: items, applicationActivities: nil)
        sheet.completionWithItemsHandler = { _, _, _, _ in done?() }
        if let popover = sheet.popoverPresentationController {
            popover.sourceView = top.view
            popover.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 1, height: 1)
            popover.permittedArrowDirections = []
        }
        top.present(sheet, animated: true)
    }

    /// The app's own window, not the celebrations window above it.
    static var appWindow: UIWindow? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let windows: [UIWindow] = scenes.flatMap(\.windows).filter { !CareCelebrationWindow.shared.owns($0) }
        return windows.first(where: \.isKeyWindow) ?? windows.first
    }
}

// MARK: - Buttons

/// "Share my progress" on Your progress.
struct ShareProgressButton: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Button(action: share) {
            Label(ShiftbloomGrowth.shareProgressButton, systemImage: "square.and.arrow.up")
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .tint(Theme.accent)
        .controlSize(.large)
        .accessibilityLabel(ShiftbloomGrowth.shareAccessibility)
    }

    private func share() {
        ProgressShare.share(progress: model.careProgress, milestones: model.milestonesReachedCount,
                            in: SharePresenter.appWindow)
    }
}

/// The smaller "Share" text button on the level-up sheet and the goal moment.
struct ShareTextButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(ShiftbloomGrowth.shareButton, systemImage: "square.and.arrow.up")
                .font(.headline)
                .foregroundStyle(Theme.accent)
                .frame(minWidth: 88, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(ShiftbloomGrowth.shareAccessibility)
    }
}

// MARK: - Invite a nurse friend

/// "Invite a nurse friend" with its line, opening the share sheet with the invite text.
/// In Settings it is a plain row; on Your progress it is a card.
struct InviteFriendRow: View {
    var carded = false

    var body: some View {
        ShareLink(item: ShiftbloomGrowth.inviteText(link: AppLinks.share)) {
            if carded {
                InviteFriendLabel().card().contentShape(Rectangle())
            } else {
                InviteFriendLabel()
            }
        }
        .buttonStyle(.plain)
    }
}

private struct InviteFriendLabel: View {
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "person.badge.plus")
                .font(.title3)
                .foregroundStyle(Theme.ink(.plan))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(ShiftbloomGrowth.inviteTitle)
                    .font(.headline)
                    .foregroundStyle(Theme.text)
                Text(ShiftbloomGrowth.inviteLine)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Image(systemName: "square.and.arrow.up")
                .font(.footnote)
                .foregroundStyle(Theme.ink(.plan))
                .accessibilityHidden(true)
        }
        .frame(minHeight: 44)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}
