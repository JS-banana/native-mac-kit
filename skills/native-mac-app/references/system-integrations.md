# System Integrations

## Launch at Login

```swift
import ServiceManagement

func setLaunchAtLogin(_ enabled: Bool) throws {
    if enabled {
        try SMAppService.mainApp.register()
    } else {
        try SMAppService.mainApp.unregister()
    }
}
```

- Show the toggle from `SMAppService.mainApp.status` each time the settings
  appear, not from a stored preference; the user can change it in System
  Settings.
- On `.requiresApproval`, explain and call
  `SMAppService.openSystemSettingsLoginItems()`.
- Do not use `SMLoginItemSetEnabled` (deprecated) or the archived
  LaunchAtLogin package. LaunchAtLogin-Modern is a thin wrapper over the
  same call; direct use is a dozen lines.
- Unverified: behavior when the app is self-signed and moved after
  registering. Test it on the release build before relying on it.

## Global Hotkeys

| Need | Use |
|---|---|
| A shortcut the user records and changes | KeyboardShortcuts: recorder view, storage, conflict handling, works in the sandbox |
| A fixed shortcut defined by the app | Carbon `RegisterEventHotKey`; needs no permission |
| Observing or changing other input (mouse, media keys, every keystroke) | `CGEventTap`; needs Accessibility or Input Monitoring |

Register hotkeys at launch in the app delegate, never in a view's `.task`
or `onAppear`. Otherwise the app has no hotkey when it starts from a login
item or a widget and no window has appeared yet.

## Preferences and Secrets

- `@AppStorage` for simple values read in views.
- Defaults (sindresorhus) for typed keys that model code or several
  processes read.
- Secrets (tokens, passwords) go in the Keychain, never in UserDefaults or
  files. Keychain access control matches the app's code signature, so an
  ad-hoc build asks for keychain access again after every update; a stable
  signing identity avoids this.

## Permissions

| Permission | Check | Request | System Settings link |
|---|---|---|---|
| Accessibility | `AXIsProcessTrusted()` | `AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)` | `x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility` |
| Screen Recording | `CGPreflightScreenCaptureAccess()` | `CGRequestScreenCaptureAccess()` | `...?Privacy_ScreenCapture` |
| Input Monitoring | `IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted` | `IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)` | `...?Privacy_ListenEvent` |

The Accessibility option key is written as a string literal because Swift 6
rejects the imported global `kAXTrustedCheckOptionPrompt` as not
concurrency-safe.

Pattern (Ice's `Permission.swift` is a good model):

- Describe each permission once: title, why the app needs it, `check`,
  `request`, and the settings URL.
- Ask in context, when the user reaches the feature, after saying why.
- While the onboarding or feature view is visible, poll `check` about once a
  second, update the view when it flips, and stop polling when granted or
  when the view goes away.
- Grants survive updates only when every build carries the same signing
  identity. After an identity change, stale entries can be cleared with
  `tccutil reset All <bundle-id>` (or a single service such as
  `tccutil reset Accessibility <bundle-id>`); tell the user before doing it.
- The development identity (`<id>.dev`) has its own grants, so testing
  never disturbs the installed app's.

## Helper Processes

Keep the resident app small by moving heavy, occasional work out of it:

- Vision, PDFKit, Core ML, or large parsers run in a helper executable or an
  XPC service that starts on demand and exits when done.
- A long-running background job (a watcher, a monitor) may be a separate
  lightweight agent process so the main app can quit its windows entirely.
- Helpers live inside the bundle (`Contents/Helpers` or
  `Contents/XPCServices`) and are signed before the app (see
  [Distribution](distribution.md#sign-the-bundle)).

## Automation Entry Points

- A URL scheme (`CFBundleURLTypes`) lets scripts and other apps drive the
  app (`<app>://action?...`). The development build registers its own scheme
  so links never open the wrong copy.
- App Intents expose actions to Shortcuts and Spotlight, and are the
  mechanism for interactive widgets.
