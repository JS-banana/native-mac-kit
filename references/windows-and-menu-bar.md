# Windows and Menu Bar

## App Entry

```swift
@main
struct ExampleApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model = AppModel()

    var body: some Scene {
        // Window, WindowGroup, or Settings scenes; see below.
    }
}
```

The delegate owns AppKit objects: the status item, panels, and windows
the app manages itself. Pass the root model to it in
`applicationDidFinishLaunching`, or create the model in the delegate and
read it from the App.

## Menu Bar Item

| Need | Use |
|---|---|
| A plain menu of actions (open, settings, quit) | `MenuBarExtra("Name", systemImage: "...") { ... }.menuBarExtraStyle(.menu)` |
| A custom popover or panel, a hotkey that toggles it, observable open state, or an icon that updates often | `NSStatusItem` plus an `NSPanel` or `NSPopover`, owned by the app delegate |
| Pure SwiftUI `MenuBarExtra(.window)` | Only when none of the above applies |

Why the AppKit path is the default for anything beyond a menu:
`MenuBarExtra` has no API to open or close itself or to reach its
`NSStatusItem` or window. Libraries that add this (MenuBarExtraAccess) work
by reflection and may break with any macOS release. Apps that started on
`MenuBarExtra(.window)` have moved off it after labels stopped refreshing
after sleep, idle display cycles, and wrong popover sizes.

**Status item**

- `NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)`;
  keep a strong reference for the app's lifetime.
- Use a template image (SF Symbol, or an image with `isTemplate = true`) so
  it adapts to the menu bar's appearance, and give it an accessibility
  description.
- For a live title reserve space for representative values and unit
  changes. Keep the mark's bounds fixed. Update the button only when its
  displayed value changes. Check the [actual placement](verification.md#menu-bar-and-dock)
  alongside the user's other items.
- When collapsing live text under tight menu bar width (such as a notch
  display), observe `NSApplication.didChangeScreenParametersNotification`
  and the status button window's move, resize, and screen-change
  notifications so the text auto-recovers without a click when space
  returns. Never couple temporary visual collapse to stopping background
  sampling, or the item stays stuck hidden.
- Left click toggles the panel; right click or Control-click may show a
  menu.

**Panel and Popover**

- Subclass `NSPanel` with `.nonactivatingPanel` so opening it does not
  steal activation from the frontmost app; `isFloatingPanel = true`,
  `level = .statusBar`, and
  `collectionBehavior = [.auxiliary, .stationary, .moveToActiveSpace, .fullScreenAuxiliary]`.
- To accept text input, the panel must be able to become key: keep a
  titled style mask with a hidden, transparent title bar and
  `.fullSizeContentView` (Maccy does this), or override `canBecomeKey` to
  return `true` on a borderless panel.
- Host SwiftUI with `contentView = NSHostingView(rootView: ...)`, passing
  the root model through `.environment`.
- Position under the status item from `statusItem.button?.window?.frame`,
  clamped to the screen's `visibleFrame`.
- Show with `orderFrontRegardless()` then `makeKey()`. Close on
  `windowDidResignKey`, on Escape, and on a click outside (a global
  `NSEvent` monitor added while open and removed on close).
- Round the corners through the content view's layer
  (`cornerRadius`, `cornerCurve = .continuous`, `masksToBounds`) with a
  clear window background.
- If using `NSPopover` instead of `NSPanel`, set `behavior = .transient`
  and release `contentViewController = nil` in `popoverDidClose(_:)` when
  `!popover.isShown` so closed SwiftUI views stop tracking state and
  holding memory.
- While the app runs as `.accessory` with no regular window open, the
  system menu bar is hidden, so `Commands` shortcuts do not fire. Bind
  panel-relevant shortcuts (such as refresh or quit) directly on controls
  inside the panel or popover.

## Dock Icon and Activation

- A menu-bar-only app sets `LSUIElement` to `YES` in its Info.plist.
  Test the Dock icon only in a state where the app should appear there.
- Opening or raising a regular window from a menu-bar `.accessory` app
  has four common failure modes (cold start, policy races, popover
  animation stealing focus, and Stage Manager or multi-Space hiding):
  1. Own the window-opening path at launch (`NSWindowController` in the
     delegate, or bind `@Environment(\.openWindow)` at the App/Scene root
     rather than inside an unmounted main view) so cold start never
     drops the first open.
  2. Guard the activation-policy observer (for example with an
     `openingWindow` flag) while promoting to `.regular`; otherwise
     closing the popover can revert to `.accessory` before the window
     appears. Return to `.accessory` only when the last regular window
     closes.
  3. Dismiss any open `NSPopover` synchronously (`popover.animates = false`
     around the handoff) so its close animation does not compete for key
     focus.
  4. Bring an existing window to front cleanly: call `deminiaturize(nil)`
     if minimized; if `!window.isOnActiveSpace` and the window does not
     carry `.canJoinAllSpaces`, temporarily add `.moveToActiveSpace` and
     restore `collectionBehavior` shortly after showing; call
     `makeKeyAndOrderFront(nil)` and activate. Note that macOS 14+'s
     cooperative `NSApp.activate()` does not guarantee immediate focus
     (`activate(ignoringOtherApps:)` is marked for future deprecation);
     test the handoff under Stage Manager and across Spaces on the
     running Mac.

## Sheets and Scroll Indicators

- **Modal sheets**: follow macOS HIG by placing dismiss and primary
  actions at the trailing bottom-right with `Return` and `Esc` support,
  consistently across every sheet in the app (avoid top-right mobile
  placement).
- **Scroll indicators**: `NSScroller.preferredScrollerStyle` automatically
  switches from overlay to legacy gutter scrollbars when an external
  mouse is connected or System Settings → Appearance → "Show scroll bars"
  is set to Always. In compact popovers or tight card lists where a
  permanent gutter breaks layout, use `.scrollIndicators(.never)`
  intentionally and pair it with a clear overflow cue (see `design-taste`)
  so content is never silently truncated.

## Resident Power, Lock, and Visibility Scheduling

Resident menu-bar apps stay quiet by gating work on what is actually
visible and whether the user is present:

- **Visibility-scoped refresh**: poll continuously only for readings
  currently shown in the status bar. Refresh popover- or window-only data
  on open (reusing recent cached results and coalescing in-flight
  requests) and stop when the surface closes or is occluded
  (`NSWindow.didChangeOcclusionStateNotification` / `occlusionState`).
- **Sleep, display, and session changes**: pause timers, live sampling,
  and background network refreshes on `NSWorkspace.willSleepNotification`,
  `screensDidSleepNotification`, and `sessionDidResignActiveNotification`;
  check `CGSessionCopyCurrentDictionary()` (`kCGSessionOnConsoleKey`) at
  launch for inactive console sessions.
- **Screen lock is separate from display sleep**: a Mac can be locked
  while its display stays awake, and display wake does not mean the user
  unlocked. Apps that also pause while locked may observe the macOS
  distributed notifications `com.apple.screenIsLocked` and
  `com.apple.screenIsUnlocked` and re-check the session dictionary on
  display wake as best-effort power hints (undocumented field convention;
  never treat them as security or authorization signals). Do not burst
  missed polling intervals on unlock; refresh only visible stale items.

## Settings Window

**App with a Dock icon**: a `Settings { SettingsView() }` scene. It opens
with ⌘, from the app menu; give it one pane per topic and restore the last
pane on reopen.

**Menu-bar-only app**: the `Settings` scene is unreliable here.
`SettingsLink` inside `MenuBarExtra` misbehaves, the private
`showSettingsWindow:` selector stopped working in macOS 14, and
`openSettings` needs an existing SwiftUI render tree, so calling it from a
menu bar app does nothing on macOS 26. Two working options:

1. **Default: manage the window yourself.** An `NSWindow` (or
   `NSWindowController`) with an `NSHostingController` for the settings
   view, created once and reused; switch the activation policy as above
   while it is open. A `Window("Settings", id: "settings")` scene opened
   with `openWindow(id:)` also works when a SwiftUI scene is already alive.
   sindresorhus/Settings provides a toolbar-tabbed settings window if
   several panes are needed.
2. **Keep the `Settings` scene** with a workaround: declare a hidden 1×1
   `Window` scene before the `Settings` scene; its view holds
   `@Environment(\.openSettings)` and listens for a notification. On the
   notification: switch to `.regular`, wait about 100 ms, activate, call
   `openSettings()`, wait about 200 ms, bring the settings window forward,
   and return to `.accessory` when it closes. It depends on delays and
   scene order, so prefer option 1.

## Panels, HUDs, and Floating Windows

- `NSPanel` plus `NSHostingView` for overlays and HUDs; `.nonactivatingPanel`
  for anything that must not take focus; set `hidesOnDeactivate` on
  purpose, not by default.
- Overlays across Spaces and full-screen apps need
  `.canJoinAllSpaces` or `.moveToActiveSpace` plus `.fullScreenAuxiliary`.
- Restore window frames with `setFrameAutosaveName` instead of hand-written
  persistence.

## Materials

- Inside standard SwiftUI windows, `.background(.regularMaterial)` and
  friends are enough.
- For panels and custom windows, one wrapper (`UI/VisualEffectView.swift`):

  ```swift
  import SwiftUI

  struct VisualEffectView: NSViewRepresentable {
      var material: NSVisualEffectView.Material = .popover
      var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow

      func makeNSView(context: Context) -> NSVisualEffectView {
          let view = NSVisualEffectView()
          view.state = .active
          return view
      }

      func updateNSView(_ view: NSVisualEffectView, context: Context) {
          view.material = material
          view.blendingMode = blendingMode
      }
  }
  ```

- macOS 26 Liquid Glass: rely on system controls, toolbars, and sidebars,
  which adopt it automatically; branch with `#available(macOS 26, *)` where
  a custom surface must differ. Do not imitate glass with stacked blurs.
  Apple's guide for AppKit ships in Xcode's AdditionalDocumentation folder
  (`AppKit-Implementing-Liquid-Glass-Design.md`).
