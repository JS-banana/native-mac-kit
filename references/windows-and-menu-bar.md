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
- If the item adapts to available space, preserve the user's choices.
  Recheck layout on `NSApplication.didChangeScreenParametersNotification`,
  `NSWorkspace.didActivateApplicationNotification` and changes to the
  status window's frame, screen or occlusion state. Coalesce these
  signals. Compare the full content width with available space, which
  the collapsed width alone cannot tell you. Apply only changed layouts.
  Recover without a click or new sample. Decide [refresh demand](#resident-power-lock-and-visibility-scheduling)
  separately.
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

For an `NSPopover`, use `.transient` if outside interaction should
dismiss it. Reuse the controller when preserving view state matters.
If rebuilding on each open, save drafts separately and clear the old
controller in `popoverDidClose(_:)` only if still closed. Set a valid
`contentViewController` before every `show`. Showing without one raises
an exception.

An `.accessory` app has no menu bar. For shortcuts needed inside a
panel or popover, bind them to its controls, ensure a `.nonactivatingPanel`
can become key, and test with focus there.

## Dock Icon and Activation

A menu-bar-only app can start with `LSUIElement` set to `YES`. When an
action in a popover opens a regular window, coordinate these decisions.

- **Window ownership.** Make the opening path available before the first
  window exists. Keep an `NSWindowController` in the delegate or get
  `openWindow` from an already mounted scene. Reuse an existing target
  and deminiaturize it if needed.
- **Dock policy.** If switching to `.regular`, prevent close callbacks
  from reverting the policy during the handoff. On completion, failure
  or cancellation, account for other windows and pending opens before
  restoring the intended policy.
- **Dismissal.** Use `performClose(_:)` to allow a veto. A child window
  or nested popover can also prevent closure. Use `close()` only when
  forced dismissal is appropriate. If opening depends on dismissal,
  confirm closure and handle refusal without losing input.
  `animates = false` is a hint.
- **Activation.** Coordinate the user's request with window readiness
  and dismissal. Use `makeKeyAndOrderFront(nil)` for the target window.
  On macOS 14+, `NSApp.activate()` requests activation without guaranteeing
  it. Ignore superseded requests. [Verify](verification.md#menu-bar-and-dock)
  app activation, window visibility and keyboard focus.
- **Spaces.** Move the window only when the task calls for it. Never
  combine `.moveToActiveSpace` and `.canJoinAllSpaces`. Restore temporary
  `collectionBehavior` changes once the move completes, fails or is
  cancelled. Preserve changes owned by a newer request.

## Sheets and Scroll Indicators

- Use native action roles. For a conventional sheet with a bottom row,
  group actions at the trailing edge. Check Return and Escape against
  the intended default and cancellation behavior.
- Respect the preferred scrollbar style and allow for a gutter.
  `NSScroller.preferredScrollerStyle` depends on the user's setting
  and, in automatic mode, the pointing devices. Prefer
  `.scrollIndicators(.hidden)` (which still yields to a connected mouse
  on macOS) over `.never`; use `.never` only with an alternative way to
  scroll and a visible indication of more content.

## Resident Power, Lock, and Visibility Scheduling

Decide what needs each update. A window closing must not cancel an
independent download, sync or reminder.

- **Demand.** Combine the needs of enabled status items and visible
  views. Keep sampling needed for continuity through temporary layout
  collapse. Drop a view's own demand when closed or fully occluded.
  Reassess on open and on `NSWindow.didChangeOcclusionStateNotification`
  using `occlusionState`. Share fresh results and coalesce in-flight
  requests within the same scope.
- **Power and session.** Register with `NSWorkspace.shared.notificationCenter`
  for `willSleepNotification` / `didWakeNotification`,
  `screensDidSleepNotification` / `screensDidWakeNotification`, and
  `sessionDidResignActiveNotification` / `sessionDidBecomeActiveNotification`.
  At launch, check console status when relevant
  (`CGSessionCopyCurrentDictionary()`, `kCGSessionOnConsoleKey`).
  Pause display-only work while inactive. On every transition recheck
  all pause reasons. Once clear, refresh only stale data that is still
  needed and authorized. Skip missed intervals.
- **Lock.** A screen can wake while still locked. Console status alone
  cannot determine lock state. Treat undocumented lock signals only as
  optional power hints, never for security or authorization. See
  [evidence](evidence.md#windows).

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
