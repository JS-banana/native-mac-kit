# Evidence

Checked 2026-12-19 against macOS 27.2, Xcode 27.3, and each project's
default branch on that date. Re-check rows marked **dated** before relying
on them for a release.

**Strength**: **Apple** = Apple documentation or technote. **Official
docs** = the tool's own documentation (Sparkle, Homebrew, GitHub).
**Source** = read in the tool's source code. **Shared n** = n mature
projects follow it. **Single** = one project; a special case. **Field** =
third-party experiments, not documentation. **Observed** = checked on this
machine. **Inference** = reasoning from the sources, not observed.
**Pending** = needs a test.

## Sample

Mature projects (stars, last commit) read for these rules: Stats (44.1k,
2026-12-18), Rectangle (30.5k), Ice (30.3k; no commits since 2025-09-20),
AeroSpace (24k), CodeEdit (23.2k), Maccy (22.7k), Pearcleaner (15.3k; on
hold), Loop (12.1k), NetNewsWire (10.6k), tinycast (10.6k), whatcable
(9.5k), DockDoor (6.7k), OnlySwitch (6.1k), Atoll (5.5k), macshot (4.6k),
Claude-Usage-Tracker (3.9k). The menu bar and integration counts come from
a wider sample of 30 menu bar and utility apps. Community skills consulted:
Apple's Xcode skills, AvdLee, Dimillian, twostraws, bama.

## Project and Code

| Rule | Basis | Strength |
|---|---|---|
| Synchronized folders, one app target | Ice, CodeEdit, Loop, NetNewsWire, tinycast, macshot; tinycast dropped XcodeGen on 2026-12-18 | Shared 6 |
| Local packages or `Shared/` only for multi-target sharing | NetNewsWire `Modules/`, Loop `Shared/`, Stats frameworks for its widget | Shared 3 |
| Pure Swift package plus bundle script for tiny tools | codmate, whatcable, bama template, Dimillian `macos-spm-app-packaging` | Shared 2 mature + skills |
| Swift 6, main-actor default isolation, approachable concurrency | Maccy (app target), NetNewsWire (Swift 6.2, warnings as errors), tinycast | Shared 3 |
| `@Observable` root model, environment injection | Apple `swiftui-specialist` (dataflow); Maccy `AppState`; tinycast `AppCore` | Apple + Shared 2 |
| No DI framework, no TCA | none of 6 mid-size apps use either | Shared 6 |
| Feature folders | CodeEdit `Features/`, tinycast `Features/<X>/{Model,Service,UI}` | Shared 2 |
| Model and service code free of UI imports, enforced by lint | tinycast `model_purity` custom rule | Single |
| Development identity with its own bundle id and URL scheme | tinycast (`Tinycast Dev.app`, `.dev`, `tinycast-dev://`) | Single; low cost |
| Central tokens file for spacing and radii | tinycast `DesignSystem/Theme.swift`, bama `UI/Grid.swift`; the six mid-size apps keep constants near use (Maccy `Popup.swift`) | Single + skill; chosen as an agent constraint |
| System semantic colors, no palette file | Maccy, Loop, Stats, Ice (0–2 color sets); CodeEdit 1 used custom color | Shared 5 |
| Prefixed shared component folder | Ice `UI/IceUI/`, CodeEdit `Features/CodeEditUI/`, Loop via its Luminare package | Shared 3 |
| Length rules off in lint | `.swiftlint.yml` of Stats, Ice, CodeEdit, Maccy, NetNewsWire disable length and complexity rules | Shared 5 |
| Pin the formatter version | DockDoor `BuildTools/Package.swift` | Single |
| CI: tests with signing off, plus a Release build | macshot `tests.yml` ("catches strict-concurrency errors that Debug builds let through") | Single; Stats and NetNewsWire run lint and tests |
| Tests cover logic, not UI | all six; only Maccy and CodeEdit have UI test targets | Shared 6 |
| "A passing test does not prove a fix" in AGENTS.md | NetNewsWire `CLAUDE.md` | Single |
| Read-before table and invariants per feature doc | tinycast `AGENTS.md`, `docs/features/*` | Single |

## Windows

| Rule | Basis | Strength |
|---|---|---|
| `@main App` with `@NSApplicationDelegateAdaptor` | Ice, CodeEdit, Loop, Maccy | Shared 4 |
| `NSStatusItem` for anything beyond a plain menu | 25 of 30 menu bar apps; Maccy keeps a hidden `MenuBarExtra` only to satisfy SwiftUI | Shared 25/30 |
| `MenuBarExtra` limits | no open/close API (FB10185203, FB11984872, FB23963646, per MenuBarExtraAccess README); ClaudeBar migration notes: labels stop after sleep, idle display cycles, popover sizing | Field |
| `NSPanel` plus `NSHostingView` for panels | Maccy `FloatingPanel.swift`, Ice, Loop, Stats `PopupWindow` | Shared 4 |
| Panel style: non-activating, titled with hidden title bar | Maccy `FloatingPanel.swift` | Single |
| `LSUIElement` for menu-bar-only apps | 25 of 30 | Shared 25/30 |
| Switch activation policy while a window is open | 10 of 30 | Shared 10/30 |
| `Settings` scene in apps with a Dock icon | SwiftUI's `Settings` scene is Apple's API for the app-menu Settings window (⌘,); mid-size apps with custom needs still use their own windows (CodeEdit `Window(id:)`, NetNewsWire xib) | Apple; a default, not shared practice |
| Avoid the `Settings` scene in menu-bar-only apps | 0 of 6 mid-size apps use it; steipete, "Showing Settings from macOS Menu Bar Items" (2025): `SettingsLink` unreliable, private selector gone in macOS 14, `openSettings` does nothing on macOS 26 without a render tree, hidden-window recipe | Shared 6 + Field; **dated** |
| One `NSVisualEffectView` wrapper | Ice, Maccy, Loop, CodeEdit each have one | Shared 4 |
| Liquid Glass via system controls and `#available` branches | Maccy `Popup.swift`; Apple AdditionalDocumentation in Xcode | Apple + Single |

## Integrations

| Rule | Basis | Strength |
|---|---|---|
| `SMAppService.mainApp` directly | 17 of 30; LaunchAtLogin-Modern in 3 (last release 2023-12); old LaunchAtLogin archived 2024-06 | Shared 17/30 |
| KeyboardShortcuts for user-set hotkeys | 8 of 30 (3.1.0, 2026-09-11); Carbon `RegisterEventHotKey` in 7; `CGEventTap` in 9 for input interception | Shared 8/30 |
| `@AppStorage`, Defaults when shared | `@AppStorage` 6 of 30; Defaults 3 (9.0.9, 2026-06) | Shared |
| Permission check, poll, deep link | `AXIsProcessTrusted` in 13 of 30; `CGPreflightScreenCaptureAccess` in 7; Ice `Permission.swift` polls every second | Shared 13/30 |
| `tccutil reset` after an identity change | macshot README | Single |
| Keychain prompts again after ad-hoc updates | follows from TN3127: keychain ACLs match the code requirement | Inference |
| Heavy frameworks in helpers | tinycast helpers (Vision, PDFKit, Core ML), macshot OCR XPC service, Pearcleaner Sentinel (~2 MB) | Shared 3 |
| Swift 6 rejects `kAXTrustedCheckOptionPrompt` | `swiftc -swift-version 6` (Xcode 27.3): "reference to var 'kAXTrustedCheckOptionPrompt' is not concurrency-safe" | Observed |

## Widgets

| Rule | Basis | Strength |
|---|---|---|
| Mature widget apps all use Developer ID | Stats (notarytool in CI), whatcable, Claude-Usage-Tracker; OnlySwitch signing not confirmed | Shared 3–4; **dated** |
| ad-hoc and self-signed extensions purged by `chronod` | macterm PR #445, vibes PR #41, MenuBarHome PR #460 (macOS 27.2.1), ai-usage-widget README (macOS 26) | Field; **dated** |
| ad-hoc widget observed working | an ad-hoc-signed DMG build on macOS 27.2; west-time-and-timer release notes | Field; conflicts with the row above |
| Free-path result | the test in [Widgets](widgets.md#free-path-test) | **Pending** |
| Widget must be sandboxed | Apple Developer Forums thread 738407 | Field |
| App Group naming and Team ID check | Apple, "Configuring app groups" | Apple |
| Refresh budget, entry spacing, exemptions | Apple, "Keeping a widget up to date" | Apple |
| Interactive widgets via App Intents, `perform()` in the extension | Apple, "Adding interactivity to widgets and Live Activities" | Apple |
| Check placements before reloading | Stats `Kit/helpers.swift`; Apple sample | Apple + Single |
| Home-relative read-only exception for host-written files | Claude-Usage-Tracker `WidgetSnapshotService` | Single |
| Version mismatch hides widgets | Stats issue #3342 | Single |
| Per-second timelines burn CPU | Stats issue #3604 | Single |
| Stale extension after update; `pluginkit -a` re-registration | whatcable `App.swift`, issues #218 and #262; observed on an ad-hoc build | Single + Field |

## Distribution

| Rule | Basis | Strength |
|---|---|---|
| Ad-hoc requirement is the code hash | Apple TN3127 | Apple |
| Self-signed keeps grants across builds | Apple TN2206 (requirement = identifier + certificate); tinycast `docs/signing.md`; yabai wiki | Apple + Shared 2 |
| Self-signed recipe | tinycast `docs/signing.md` §1 | Single |
| Control-click no longer bypasses Gatekeeper | Apple developer news (macOS 15); Apple support 102445 | Apple; **dated** |
| Notarization needs Developer ID | Apple, "Notarizing macOS software before distribution" | Apple |
| Free accounts lack iCloud, push, Sign in with Apple, distribution | Apple capability table and membership comparison | Apple; **dated** |
| App Groups unreliable without a Team ID | Apple "Configuring app groups"; forum 721701 (Quinn); MenuBarHome PR #460 (`Code=513`) | Apple + Field |
| Sparkle EdDSA, keys, tools | sparkle-project.org documentation | Official docs |
| Sparkle library validation caveat with ad-hoc | Sparkle documentation ("may not let your application load Sparkle") | Official docs |
| Sparkle accepts EdDSA or code-signature match; clears quarantine | Sparkle source `SUUpdateValidator.m`, `SUPlainInstaller`; discussion #2964 | Source |
| Sparkle in 4 of 6 mid-size apps; also macshot, DockDoor, Atoll, Rectangle | dependency files | Shared |
| `--ed-key-file -` in CI; `-s` deprecated | Sparkle security and reliability notes (2.2.2) | Official docs |
| CI keychain import steps | GitHub docs, "Signing Xcode applications" | Official docs; self-signed untested |
| No `--deep` with extensions | Apple TN2206; Sparkle docs | Apple |
| Homebrew: official casks failing Gatekeeper disabled 2026-09-01; `--no-quarantine` removed; taps unchecked; full-name install; `postflight_steps` | brew.sh 5.0 and 6.0 posts, Homebrew PR #23363, discussion #6482, Taps docs, AeroSpace cask | Official; **dated** |
| Runner labels and dates | actions/runner-images README, issue #15456 | Official; **dated** |

## Verification

| Rule | Basis | Strength |
|---|---|---|
| Snapshot mode with fixture store, light and dark, `screencapture -l` | bama `new-mac-app/template/.../Snapshot.swift` | Single + skill |
| swift-snapshot-testing limits on macOS | its source (`#if os(iOS) || os(tvOS)` for SwiftUI), issues #305, #428 | Source |
| Xcode MCP tools need Xcode running | Apple, "Giving external agents access to Xcode"; `xcrun mcpbridge` present in Xcode 27.3 | Apple |
| Peekaboo | openclaw/Peekaboo 4.9.x (2026-12) | Official repo |
| Apple skills export command | `xcrun agent skills export --help` in Xcode 27.3 | Observed |
| Code snippets in these references compile | `swiftc -typecheck -swift-version 6` against the macOS SDK in Xcode 27.3 (render, materials wrapper, login item, permissions, widget reload) | Observed; not run |

## Not Adopted

| Proposal | Why not |
|---|---|
| XcodeGen or Tuist as the default | synchronized folders solve the merge problem; tinycast removed XcodeGen |
| A 250-line file limit in lint | mature projects disable length rules |
| A shared remote UI component package | apps differ in theme; components are copied into each project instead |
| Periphery as a required gate | open-source repository archived in 2026; now a commercial product, free for personal use; optional |
| swift-snapshot-testing as the visual check | see Verification above |
