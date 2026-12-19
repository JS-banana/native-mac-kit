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
or `onAppear`; otherwise the app has no hotkey when it starts from a login
item or a widget and no window has appeared yet.

## Preferences and Secrets

- `@AppStorage` for simple values read in views; Defaults (sindresorhus)
  for typed keys that model code reads. Sharing with extensions:
  [Data](data.md#choose-the-store); migrations and versions:
  [Data](data.md#versions-and-migrations).
- Secrets go in the Keychain, never in defaults or files. macOS has two
  keychain models: the file-based keychain, whose items carry an access
  list tied to the creating app's code requirement, and the data
  protection keychain, which needs a keychain access group entitlement.
  Without a paid account, use the file-based keychain (`SecItemAdd` without
  `kSecUseDataProtectionKeychain`). An app whose code requirement changes
  between builds (ad-hoc signing) can trigger access prompts after updates;
  verify credential access across a real update of the release build.

## Privacy Permissions

| Permission | Check | Request | System Settings link |
|---|---|---|---|
| Accessibility | `AXIsProcessTrusted()`; per target app on macOS 27.3+ (below) | `AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)` | `x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility` |
| Screen Recording | `CGPreflightScreenCaptureAccess()` | `CGRequestScreenCaptureAccess()` | `...?Privacy_ScreenCapture` |
| Input Monitoring | `IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted` | `IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)` | `...?Privacy_ListenEvent` |

The Accessibility option key is a string literal because Swift 6 rejects
the imported global `kAXTrustedCheckOptionPrompt` as not concurrency-safe.
Calendar, Reminders, Contacts, and other framework permissions are in
[Apple capabilities](apple-capabilities.md).

**Accessibility on macOS 27.3 and later** (dated): users can allow an app
to control only some apps. `AXIsProcessTrusted()` returns true when the app
is trusted for all apps or allowed for at least one. To check specific
targets, pass `kAXTrustedCheckOptionTargetBundleIdentifier` (one bundle
identifier, an array, or `kAXTrustedCheckTargetAllApplications`) to
`AXIsProcessTrustedWithOptions`; with the prompt option the user is asked
about the targets not yet allowed. The result is advisory: each request to
another app can still fail with `kAXErrorAPIDisabled`, and access can change
at any time. Handle that error on every call, never cache the check, and
guard the new keys with `#available(macOS 27.3, *)`. The keys exist only in
the macOS 27.3 SDK: using them raises the build requirement to Xcode 27.3,
and CI must select that Xcode explicitly, since `#available` does not help
an older SDK compile them.

Pattern (Ice's `Permission.swift` is a good model):

- Describe each permission once: title, why the app needs it, `check`,
  `request`, and the settings URL; keep a manual path ("open System
  Settings → Privacy & Security") in case a deep link stops working.
- Ask in context, when the user reaches the feature, after saying why.
- While the onboarding or feature view is visible, poll `check` about once a
  second and update the view when it flips; stop when the view goes away.
  A granted check is not proof: the feature still handles refusal at use.
- Grants follow the code signature's designated requirement, so they carry
  across builds only when each new build satisfies the requirement the
  grant recorded. A stable self-signed certificate does; ad-hoc signing
  does not. After an identity change, `tccutil reset <Service> <bundle-id>`
  (for example `Accessibility`, or `All`) clears stale entries; tell the
  user before running it.
- The development identity (`<id>.dev`) has its own grants, so testing
  never disturbs the installed app's.

## Helper Processes

A separate process costs signing, packaging, IPC, and lifecycle code; add
one when it pays for itself:

- Measured memory or launch cost from a heavy framework used rarely (Vision,
  PDFKit, Core ML) in an app that stays resident.
- Work that must outlive or be isolated from the main app: a long-running
  watcher, a crash-prone parser, privileged work.

Helpers live inside the bundle (`Contents/Helpers` or
`Contents/XPCServices`), start on demand, exit when idle, and are signed
before the app ([Distribution](distribution.md#sign-the-bundle)). Decide
their sandbox and entitlements with the main app's
([New app](new-app.md#3-check-capabilities-and-sandbox)).

## Automation Entry Points

- A URL scheme (`CFBundleURLTypes`) lets scripts and other apps drive the
  app; validate every parameter and confirm sensitive actions
  ([Apple capabilities](apple-capabilities.md#url-schemes-and-automation)).
- App Intents expose actions to Shortcuts and Spotlight and power
  interactive widgets.
