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
- Left click toggles the panel; right click or Control-click may show a
  menu.

**Panel**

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

## Dock Icon and Activation

- A menu-bar-only app sets `LSUIElement` to `YES` in its Info.plist.
  Test the Dock icon only in a state where the app should appear there.
- Opening a regular window from it: `NSApp.setActivationPolicy(.regular)`,
  activate, show the window; when the last such window closes, return to
  `.accessory`. Without the switch, macOS may open the window behind other
  apps.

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
