# Shiftbloom: first impression and the iOS widget

The wording rules of PRODUCT-v2/v3 apply: no em dashes.

## 1. Welcome: your plant sprouts (nurse onboarding)

The first onboarding screen becomes a short animated welcome. It runs once, before the
existing onboarding pages and before the snapshot intro.

1. The page background is the Today tint, and the procedural plant (NURSE-PROGRESS section 4)
   sits in the centre at 220 points.
2. Animation, about 2.4 s in all:
   - the pot fades and rises in (0.4 s);
   - the seed drops into the soil (0.3 s);
   - the plant grows from level 1 to level 3: the stem draws upward and two leaves unfold
     (1.2 s);
   - a small sparkle pops at the top (0.3 s).

   With Reduce Motion on, show level 3 straight away with a fade. There is a light haptic
   when the leaves open.
3. Text fades in under the plant:
   - title "Welcome to Shiftbloom";
   - line "Burnout care for nurses, built around every shift.";
   - a small line "Your plant grows every time you look after yourself."
4. Button: "Let's start". Then the existing onboarding continues.
5. Accessibility: the plant is decorative (hidden from VoiceOver/TalkBack), and the title
   is read first.

## 2. iOS widget: Next shift (nurse app)

This matches the Android Next shift widget (NURSE-MONTH section 2). It is a WidgetKit
extension, `ShiftbloomWidget`, embedded only in the NurseBurnoutGuard target, with a small
(systemSmall) and a medium (systemMedium) size plus the lock-screen accessoryRectangular.

- **Data:** the app writes a small JSON file to the shared App Group container
  `group.com.burnoutguard.nurse` whenever the roster, the planner's commute or the access
  changes. The file holds the next shift (kind, start date-time), the sleep window and the
  last-caffeine time, already computed by the core planner, plus `hasAccess`. The widget only
  reads it.
- **Timeline:** one entry now, and one at the next shift's start, when the next shift moves
  on. The policy is `.after(min(nextShiftStart, now + 6h))`. The app calls
  `WidgetCenter.shared.reloadAllTimelines()` after writing.
- **Look:** the Sleep tint background, in light and dark.
  - Top line: "Next shift" in the Sleep ink.
  - Large: "Night, Tue 7:00 PM".
  - Medium adds two lines: "Sleep 8:00 AM to 3:00 PM" and "Last caffeine 2:00 AM".
  - Small shows the sleep line only.
  - Lock screen: "Night, Tue 7:00 PM" and "Sleep 8:00 AM to 3:00 PM".
- **Empty or no access:** "Add your shifts" / "Plan sleep around every shift."
- **Tap:** opens the app on the Sleep tab (URL `shiftbloom://sleep`).
- **Project:**
  - Add the extension target to BurnoutGuard.xcodeproj.
  - Its own Info.plist values come through build settings (`GENERATE_INFOPLIST_FILE`,
    `INFOPLIST_KEY_CFBundleDisplayName = Shiftbloom`, the NSExtension point
    `com.apple.widgetkit-extension`).
  - The bundle id is `com.burnoutguard.nurse.widget`.
  - Both the app and the extension get `com.apple.security.application-groups` entitlements
    with the group id.
  - The extension is embedded only in the nurse app.
  - The widget compiles only the core files it needs (the shared JSON model), or reads plain
    JSON with its own small Codable struct, so it does not pull in the whole core.
  - The general app gets no App Group and no widget.
- **Accessibility:** one combined label, "Next shift: Night, Tuesday 7:00 PM. Sleep 8:00 AM
  to 3:00 PM. Last caffeine 2:00 AM."
