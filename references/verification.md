# Verification

## Levels

Report what each artifact proves. Keep a design proposal separate from
evidence about the implemented product. Record the build and source revision
when they differ from the owner's installed copy.

1. **Compiles**: Debug and Release builds succeed.
2. **Logic tests pass**: model, service, and migration tests.
3. **Rendered**: changed screens captured in light and dark with fixture
   data.
4. **Ran**: the real app, under its development identity and isolated data,
   exercised through the changed path.
5. **System behavior**: menu bar, permissions, login item, hotkeys,
   widgets, updates, observed on the real system.

Pick levels by the change: a copy fix needs 1 and 3; a new permission needs
all five; a data change adds the upgrade test from
[Data](data.md#versions-and-migrations). Native behavior nobody exercised is
reported as unverified, even when the code looks right.

## Build and Test

Use the project's commands, or the `run` helper from
[Project setup](project-setup.md#quality-gates), which keeps each command's
exit status while printing only errors and test results:

```sh
run build.log xcodebuild build -scheme <App> -destination 'platform=macOS'
run test.log  xcodebuild test  -scheme <App> -destination 'platform=macOS'
swift build && swift test          # Swift package projects
```

Never filter output in a way that hides the exit status. Run the Release
build before calling a concurrency change done.

## Before the First Run

Prove the run cannot touch real data: the identities, write paths, and
isolation checks in [Existing app](existing-app.md#take-over-safe-baseline)
apply to every app, new ones included. If a path cannot be redirected,
verify it by reading and testing the code, not by running the app.

## Native previews

Choose the smallest useful surface. Use the owner's approved references
and representative synthetic data. Keep a preview-only request outside
product targets, settings and stores. Save the editable source, fixture,
asset inputs and replay command together for the next iteration.

| Question | Start with | Verify separately |
| --- | --- | --- |
| Can we recognize the icon? | [Icon comparison](#menu-bar-and-dock) on light and dark backgrounds | Actual status item and Dock placement |
| Are grouping and text clear? | A component render or a SwiftUI preview with long and short values | Layout in the real window, including materials and keyboard navigation |
| Does the design work at two sizes? | Same fixture at normal and minimum width, inspector open and closed | Actual resizing, selection and focus restoration |
| Is the sequence easy to follow? | A short native prototype or rendered sequence | [Interaction recording](#motion-on-mac) from the development app |

Reuse snapshot mode when available. If the app is unavailable or unsafe to
launch, an isolated SwiftUI or AppKit drawing can compare proposals using
system text, symbols and the project's own marks. Label simulated input,
timers and navigation. A design movie shows timing intent. An interactive
PDF demonstrates its linked destinations. Neither verifies the live app.

## Menu bar and Dock

Run [preview-icons.swift](../scripts/preview-icons.swift) from the skill
directory with a new PNG path followed by one or more pairs of local
images. Each pair consists of a color icon and a monochrome mark whose
transparent areas include all cutouts.

```sh
xcrun swift scripts/preview-icons.swift comparison.png \
  blue.png blue-mark.svg amber.png amber-mark.svg
```

The script draws a 2× comparison sheet offscreen. Each numbered row fits
the icon into 64 and 32 pt squares and the mark into a 20 × 16 pt box,
alone and beside sample digits. It uses the mark's alpha for light and
dark treatments. These are example sizes. Use a transparent PNG for a
mark if the local SDK cannot load its SVG. Inspect at the intended scale,
including padding, alignment and the smallest gap or eye.

For a placement check use the [project's status item](windows-and-menu-bar.md#menu-bar-item)
in a safe build. Before integration, a separate preview process may show a
template `NSStatusItem` and set its own `NSApp.applicationIconImage`.
Give it an independent identity, no production services and an explicit
exit. Remove the temporary item and exit after capture. Do not replace
the user's app, edit the Dock or change system preferences for a preview.
Report which process was pictured.

- Visually locate the actual item before capturing. `isVisible` can still
  be true when the application menu obscures the item. Check for overflow
  on a crowded menu bar and verify that the intended display is active.
  Reacquire the frame after a monitor or title change.
- Check the icon alone and with wide values and unit changes. Constrain
  the width, then restore it. Expect automatic recovery without clicking.
- For a panel or popover, check anchoring, shortcuts, dismissal and
  immediate reopening while data changes. Check draft retention.
- From a popover, try a first open under `.accessory`, a hidden or
  minimized window, rapid repeat requests and a refused dismissal when
  applicable. Check for one target window, app activation, keyboard focus
  and correct Dock state on close. In Spaces or Stage Manager, check
  placement and restoration of temporary behavior after success and
  interruption.
- Check the Dock at the user's current size when the activation policy
  calls for it. Limit captures to the relevant region, inspect for private
  neighbors and label any magnification. Distinguish actual appearances
  from simulated backgrounds. If a surface cannot be seen, say so.

## Snapshot Mode

The dependable way for an agent to see its UI is a mode built into the app:

- A launch argument or environment variable (for example
  `APP_SNAPSHOT=<dir>`) makes the app load fixture data, walk through each
  page, state, and settings pane, capture each window in light and dark,
  write PNGs named `<page>-<mode>.png`, and quit.
- It refuses to run against the real data store: it requires an overridden
  store path in a temporary directory, or it exits.
- Switch appearance with `NSApp.appearance = NSAppearance(named: .aqua)` or
  `.darkAqua`; pin the time zone, locale, and "now" so images are stable.
- Capture each window with
  `screencapture -x -o -l <window.windowNumber> <path>`, which shows
  materials, sidebars, and Liquid Glass as on screen. It needs Screen
  Recording permission for the process that launched the app (the terminal
  or agent). Without it, fall back to drawing the view hierarchy, which
  leaves materials blank, and say so in the report.
- Keep the target window visible and the display awake. If controls
  look muted, compare key and inactive states before changing tint.
- Include empty, error, permission denied, long text, large numbers,
  many items and increased contrast where relevant.

bama's `new-mac-app` template has a complete implementation of this
pattern (`Snapshot.swift`).

**Component renders** without launching windows: draw an `NSHostingView` at
a fixed scale, so the pixel size does not depend on the Mac's display.

```swift
import AppKit
import SwiftUI

@MainActor
func renderPNG(_ view: some View, size: CGSize, dark: Bool, scale: CGFloat = 2) -> Data? {
    let host = NSHostingView(rootView: view
        .frame(width: size.width, height: size.height)
        .environment(\.colorScheme, dark ? .dark : .light))
    host.frame = CGRect(origin: .zero, size: size)
    host.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
    host.layoutSubtreeIfNeeded()
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
    else { return nil }
    rep.size = size
    host.cacheDisplay(in: host.bounds, to: rep)
    return rep.representation(using: .png, properties: [:])
}
```

Materials and vibrancy do not draw this way; check those surfaces through
snapshot mode or a real window capture.

Approaches that disappoint on macOS: swift-snapshot-testing has no direct
SwiftUI strategy for macOS and its pixel size follows the main display, and
SwiftUI's `ImageRenderer` skips views backed by AppKit.

## Motion on Mac

1. Identify the state change and anchor. Compare the same interaction
   with the same fixture in normal and reduced motion. In SwiftUI read
   `@Environment(\.accessibilityReduceMotion) private var reduceMotion`.
   For custom AppKit work
   consult `NSWorkspace.shared.accessibilityDisplayShouldReduceMotion`.
   Check custom drawing, status items and panels as well as the main view.
   An environment override covers only the views that read it.
2. Use the appropriate permitted input. A keyboard command or accessibility
   press cannot validate a hover or drag. Warn the user before foreground
   automation. Recheck focus and the target window after a Space or display
   change. A separate popover may require its own capture.
3. Record the actual path using the project's capture tools or, when
   permitted, a fresh output path and the target window ID. For example,
   run `screencapture -v -V 2 -l "$window_id" "$new_clip"` while triggering
   a short transition. Verify that the file is new and shows the trigger
   through the settled state. A window recording excludes the surrounding
   menu bar and Dock.
4. Inspect consecutive recorded frames around the change. Use the
   `design-taste` motion review if available. Look for overlapping controls,
   a stale result after interruption, or lost focus on panel dismissal.
   Check reduced motion without changing system settings unless authorized.
   Report simulated checks separately from system behavior.
5. After the transition, hide the window, dismiss the panel and reopen.
   Check for unnecessary redraws, timers that outlive the surface or
   replay of stale animations. Measure [idle cost](#performance-and-idle-cost)
   separately from screen recording or movie encoding.

## Native Interaction, Accessibility, Language

For changed screens, by risk:

- Keyboard: Tab order, focus on open, Escape and Return, menu shortcuts.
- VoiceOver: controls have labels; custom views expose roles and values.
  Xcode's Accessibility Inspector audits a running window.
- Text: long strings and a second language (String Catalog) do not clip;
  layouts survive larger text where the platform allows it.
- Scrolling: try a full list in a tight window with overlay and always
  visible scrollbars where available. Check keyboard and pointer access
  to the last item, especially if indicators are suppressed. Record the
  actual style. Leave system settings unchanged unless authorized.
- Errors: each failure the user can hit shows a message and a next step.

Visual quality judgments belong to design-taste.

## Performance and Idle Cost

Resident apps (menu bar, widgets, helpers) are judged by what they cost
while nobody looks at them:

- Look for near-zero idle CPU and stable memory over an hour. Check
  with Activity Monitor or `top -pid <pid>`. Investigate unnecessary
  wakeups and account for ongoing work separately.
- Exercise [resident scheduling](windows-and-menu-bar.md#resident-power-lock-and-visibility-scheduling)
  with a covered window and a still-needed status item. Check sleep,
  screen wake while locked, unlock and session return. Verify unnecessary
  work stops, independent tasks survive and missed polls never replay
  in a burst. Report simulated transitions separately.
- Work: the main thread stays responsive during the heaviest operation;
  record a trace with Instruments or `xctrace` (Apple's `xctrace` skill
  covers triage) before and after a performance change.
- Report numbers, not impressions.

## Running the Real App

- Run the development build, never the user's installed copy or real data.
- Window captures: `screencapture -l <windowID>` or Peekaboo
  (`peekaboo see --app <name> --json` returns a screenshot plus an
  accessibility map and needs Screen Recording and Accessibility).
- Xcode MCP: `xcrun mcpbridge` (Xcode 26.3 and later) offers builds, logs,
  preview rendering, and tests when Xcode is running with the project open
  and the user approves; Xcode 27 adds a headless server (`xcrun mcp-server`,
  preview) whose setup steps need administrator approval from the user.
  Detect what is available instead of assuming.
- Some steps need the user: granting privacy permissions, adding a widget,
  unlocking the Mac, approving a first open. Batch them into one request
  with exact steps.

## Reporting

For each claim, name the command or action, the result and where to
find the evidence. For visual work, pair the accepted reference with the
same state in the build. Include fixture, size, scale, appearance and
motion setting when they affect the comparison. List the remaining gaps
and their causes. Release candidates also go through
[Release acceptance](distribution.md#release-acceptance).
