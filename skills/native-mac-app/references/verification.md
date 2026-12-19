# Verification

## Levels

Report each level separately; a higher level is never implied by a lower
one.

1. **Compiles**: Debug and Release builds succeed.
2. **Logic tests pass**: model and service tests.
3. **Rendered**: changed screens captured in light and dark with fixture
   data.
4. **Ran**: the real app, under its development identity, exercised through
   the changed path.
5. **System behavior**: menu bar, permissions, login item, hotkeys,
   widgets, updates, observed on the real system.

Native behavior nobody exercised is reported as unverified, even when the
code looks right.

## Build and Test

```sh
set -o pipefail
xcodebuild build -scheme <App> -destination 'platform=macOS' | grep -E "error:|warning:|\*\*" || true
xcodebuild test  -scheme <App> -destination 'platform=macOS' | grep -E "error:|Test (Suite|Case).*(passed|failed)|\*\*" || true
swift build && swift test          # Swift package projects
```

Check the exit status, not just the filtered text. Run the Release build
before calling a concurrency change done.

## Snapshot Mode

The dependable way for an agent to see its UI is a mode built into the
app:

- A launch argument or environment variable (for example
  `APP_SNAPSHOT=<dir>`) makes the app load fixture data, walk through each
  page, state, and settings pane, capture each window in light and dark,
  write PNGs named `<page>-<mode>.png`, and quit.
- It refuses to run against the real data store: it requires an
  overridden store path in a temporary directory, or it exits.
- Switch appearance with `NSApp.appearance = NSAppearance(named: .aqua)` or
  `.darkAqua`; pin the time zone, locale, and "now" so images are stable
  between runs.
- Capture each window with
  `screencapture -x -o -l <window.windowNumber> <path>`, which shows
  materials, sidebars, and Liquid Glass as on screen. It needs Screen
  Recording permission for the process that launched the app (the terminal
  or agent). Without it, fall back to drawing the view hierarchy, which
  leaves materials blank, and say so in the report.
- The capture only works while the window is visible: unhide the app,
  activate it, and keep the display awake for the run.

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
SwiftUI's `ImageRenderer` skips views backed by AppKit. Xcode's preview
rendering through its MCP tools works, but needs Xcode running with the
project open.

## Running the Real App

- Run the development build (`<id>.dev`, its own name, data folder, and
  grants), never the user's installed copy or real data.
- Window captures: `screencapture -l <windowID>` or Peekaboo
  (`peekaboo see --app <name> --json` returns a screenshot plus an
  accessibility map; it needs Screen Recording and Accessibility).
  design-taste's process reference covers capture and motion-recording
  commands in more depth.
- Xcode's MCP bridge (`xcrun mcpbridge`, Xcode 26.3 and later) offers builds,
  build logs, preview rendering, and tests, once Xcode is running with the
  project open and the user approves the connection.
- Some steps need the user: granting privacy permissions, adding a widget to
  the desktop, unlocking the Mac, approving a first open. Batch them into one
  request with exact steps instead of asking one at a time.

## Data Safety While Testing

- Tests and automated runs use temporary stores; nothing automated opens
  the user's real data.
- Before a change that migrates or rewrites stored data, back up the store
  and test the migration on a copy.
- A failed open or migration keeps the original data and reports the
  error; it never deletes and recreates the store, and never silently falls
  back to an empty one.

## Reporting

For each claim, name the command or action, its exit status or what was
observed, and where captures were saved. End with what was not verified and
why.
