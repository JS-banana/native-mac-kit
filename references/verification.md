# Verification

## Levels

Report each level separately; a higher level is never implied by a lower
one.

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

Prove the run cannot touch real data: the development identity is active,
every store root resolved to a development or temporary location, and no
shared suite, App Group, keychain query, synced folder, or external
account (Calendar, Reminders, a server) points at the user's real data
([Existing app](existing-app.md#take-over-safe-baseline)). If one cannot be
redirected, verify that path by reading and testing the code, not by
running the app.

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
- The capture works only while the window is visible: unhide the app,
  activate it, and keep the display awake for the run.
- Include the states from the brief: empty, error, permission denied, long
  text, large numbers, many items.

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

## Native Interaction, Accessibility, Language

For changed screens, by risk:

- Keyboard: Tab order, focus on open, Escape and Return, menu shortcuts.
- VoiceOver: controls have labels; custom views expose roles and values.
  Xcode's Accessibility Inspector audits a running window.
- Text: long strings and a second language (String Catalog) do not clip;
  layouts survive larger text where the platform allows it.
- Errors: each failure the user can hit shows a message and a next step.

Visual quality judgments belong to design-taste.

## Performance and Idle Cost

Resident apps (menu bar, widgets, helpers) are judged by what they cost
while nobody looks at them:

- Idle: CPU near zero, no timers firing more often than the data changes,
  memory flat over an hour. Check with Activity Monitor (Energy and CPU
  tabs) or `top -pid <pid>`.
- Work: the main thread stays responsive during the heaviest operation;
  record a trace with Instruments or `xctrace` (Apple's `xctrace` skill
  covers triage) before and after a performance change.
- Report numbers, not impressions.

## Running the Real App

- Run the development build, never the user's installed copy or real data.
- Window captures: `screencapture -l <windowID>` or Peekaboo
  (`peekaboo see --app <name> --json` returns a screenshot plus an
  accessibility map; it needs Screen Recording and Accessibility).
  design-taste's process reference covers capture and motion recording.
- Xcode MCP: `xcrun mcpbridge` (Xcode 26.3 and later) offers builds, logs,
  preview rendering, and tests when Xcode is running with the project open
  and the user approves; Xcode 27 adds a headless server (`xcrun mcp-server`,
  preview) whose setup steps need administrator approval from the user.
  Detect what is available instead of assuming.
- Some steps need the user: granting privacy permissions, adding a widget,
  unlocking the Mac, approving a first open. Batch them into one request
  with exact steps.

## Reporting

For each claim, name the command or action, its exit status or what was
observed, and where captures and logs were saved. End with what was not
verified and why. Release candidates also go through
[Release acceptance](distribution.md#release-acceptance).
