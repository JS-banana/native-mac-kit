---
name: native-mac-app
description: >
  Build, take over, change, and ship native macOS apps (Swift, SwiftUI,
  AppKit): project setup, menu bar items, windows, widgets, stored data and
  migrations, Apple frameworks and permissions, signing, Sparkle updates,
  and releases. Use for Mac app work such as "做个菜单栏小工具", "接手这个
  Mac 项目", "加桌面小组件", "改数据结构", "怎么签名发布". Not for iOS-only,
  Electron, or Tauri apps, or SwiftUI idioms and visual design alone.
license: MIT
---

# Native Mac App

Agents building Mac apps tend to reinvent the same decisions every time
and to change an existing app without understanding it. This skill gives
one path for each situation, from a new app's design to a late change in
an app someone relies on, and the app-level decisions behind it: project
structure, data, windows and the menu bar, Apple frameworks, verification,
and release, including without the paid Apple Developer Program.

## What Lives Elsewhere

Load these when installed instead of restating them:

- **Apple's Xcode skills**, shipped with Xcode 27: `swiftui-specialist` for
  SwiftUI idioms and performance, `app-intents-specialist` for App Intents
  and Shortcuts, `building-document-based-swiftui-applications` for
  document apps, and `xctrace` for performance traces. Export them with
  `xcrun agent skills export --output-dir <skills dir> --replace-existing`
  and again after each Xcode update. Without Xcode 27, use AvdLee's SwiftUI
  skill for SwiftUI.
- **Swift concurrency**: AvdLee's Swift Concurrency skill.
- **Visual quality** (spacing values, hierarchy, themes, motion, reviews):
  design-taste. This skill owns native behavior and engineering; that one
  owns how it looks and feels.
- **API facts**: the current SDK headers, Xcode's documentation search, or
  developer.apple.com (sosumi.ai serves it as Markdown). Never rely on
  remembered APIs; the macOS SDK changes behavior between point releases.

## Rule Strength

Defaults come from Apple's documentation and Xcode's templates, or from
practice shared by several mature open-source Mac apps; a few are
deliberate constraints for agents and say so. [Evidence](references/evidence.md)
lists each rule's sources, strength, and check date. Precedence: the
project's own AGENTS.md and records, then Apple, then shared practice, then
a single project's choice. Signing, Gatekeeper, permission, and widget
behavior change between macOS releases; re-check rows marked dated before a
release depends on them.

## Pick the Situation

| Situation | Path | Read |
|---|---|---|
| A new app | Shape the product, choose surfaces and capabilities, set up the project, ship one working flow, then widen | [New app](references/new-app.md) |
| An existing app, especially one the owner cannot read | Establish a safe baseline, a project map, and a gap list before changing anything | [Existing app](references/existing-app.md) |
| A feature or fix in an app | Classify the change, then follow its tier | [Change tiers](#change-tiers) |
| A new surface in an app (menu bar item, widget, helper, settings) | Surface checklist, then the topic reference | [Existing app](references/existing-app.md#add-a-surface), plus the topic |
| A late requirement change | Impact analysis across surfaces, stored data, settings, and docs | [Existing app](references/existing-app.md#late-requirement-changes) |
| Stored data, a schema change, a migration | | [Data](references/data.md) |
| Calendar, Reminders, notifications, Shortcuts, extensions, other Apple frameworks | Capability check before design | [Apple capabilities](references/apple-capabilities.md) |
| Windows, menu bar, settings, Dock behavior, materials | | [Windows and menu bar](references/windows-and-menu-bar.md) |
| Launch at login, hotkeys, preferences, Accessibility and other privacy permissions, helpers | | [System integrations](references/system-integrations.md) |
| Desktop widgets | | [Widgets](references/widgets.md) |
| Project system, build settings, layout, CI checks | | [Project setup](references/project-setup.md) |
| Signing, updates, releases, Homebrew | | [Distribution](references/distribution.md) |
| Slowness, idle cost, misbehavior | Measure before changing code | [Existing app](references/existing-app.md#slow-or-misbehaving-apps), [Verification](references/verification.md#performance-and-idle-cost) |
| Proving a change works | | [Verification](references/verification.md) |

Load only what the task touches; a change that crosses topics (a widget
that shows stored data, a permission a helper needs) loads each one.

## Change Tiers

- **Simple**: one surface, existing patterns, no new stored data,
  permission, target, process, or release change. Implement, then verify to
  the level the change needs.
- **Complex**: a new or changed stored format, a new permission or Apple
  framework, a new target or surface, background or long-running work,
  cross-process data, or a signing or release change. Before code, write a
  short plan in the project's docs: what the user sees, entry points
  touched, data and migration, invariants that must hold, and how it will
  be verified. Then build it in slices that each run.
- **Compatibility-affecting** (changes the format or meaning of stored data
  or settings, a file or URL contract, or a behavior users rely on daily): a
  complex change plus an upgrade test, with real-shaped data, from the build
  users actually have.

## Defaults for New Code

In an existing app, follow its established patterns; propose moving toward
these defaults as a separate, explicit change, never as a side effect.

**Project and code**

- One app target in an Xcode project with synchronized folders, so adding a
  file never touches `project.pbxproj`. Add local packages or a `Shared/`
  folder only when a second target shares code. A tiny utility without
  extensions may be a Swift package plus a bundle script.
- Decide App Sandbox per target before creating it: Xcode's macOS app
  template turns the sandbox on, and Accessibility control of other apps,
  arbitrary file access, and some helpers do not work inside it. Widgets
  and other app extensions are always sandboxed.
- Swift 6 language mode with main-actor default isolation (Xcode's template
  default) and approachable concurrency. Keep work on the main actor until
  measurement shows it blocks the UI; then mark that work `@concurrent`,
  move it into an actor, or into a helper process. A plain `nonisolated
  async` function runs on its caller's actor under these settings.
- One `@MainActor @Observable` root model owns the feature models; views
  receive the feature model they use through the environment. No
  dependency-injection framework, no TCA, no new `ObservableObject`.
- Feature folders, a shared `UI/` folder, and a `Platform/` folder wrapping
  AppKit and system APIs; model and service code does not import SwiftUI or
  AppKit, so logic is testable without a window.

**Look and behavior**

- System semantic colors and materials; spacing, radii, and fixed sizes in
  one small tokens file that views must use. Mature apps keep such
  constants near their use; the central file is a constraint for agents,
  which otherwise invent new values in each view.
- Menu bar item: `NSStatusItem` with an `NSPanel` or `NSPopover`;
  `MenuBarExtra(.menu)` only for a plain menu. Settings: the `Settings`
  scene in a Dock app, a self-managed window in a menu-bar-only app.

**Data, integrations, shipping**

- Settings in UserDefaults with a version key for migrations; user data in
  `Application Support/<bundle id>/`; one owner writes each store; never
  delete a store holding user data to recover from an error.
- `SMAppService` for launch at login, KeyboardShortcuts for user-set
  hotkeys, `os.Logger` with the bundle id as subsystem, String Catalogs for
  text.
- Builds that users update are signed with one stable identity: a
  self-signed certificate without a paid account, Developer ID with one.
  Updates through Sparkle 2 with an EdDSA key. CI builds and tests every
  push; releases come from tags.

## Hard Limits Without a Paid Account

Say these before designing anything that depends on them, and offer the
alternative:

- No iCloud (CloudKit, documents, key-value store), push notifications,
  Sign in with Apple, time-sensitive notifications, or notarization. Sync
  through files, a folder the user picks, or a server the user controls.
- App Groups are unreliable in distributed builds without a Team ID.
- Public downloads show Gatekeeper's warning once; the user opens the app
  through System Settings → Privacy & Security → Open Anyway.
- Desktop widgets and some app extensions are unresolved; read
  [Widgets](references/widgets.md) and
  [Apple capabilities](references/apple-capabilities.md) before promising
  one.

## Working Method

1. **Read what exists**: the project's AGENTS.md, architecture map, design
   record, and the code paths involved. No map yet in an existing app: make
   one first ([Existing app](references/existing-app.md)).
2. **Name the situation and tier**, then load only the references above
   that apply.
3. **Build through the defaults** or the project's own patterns. Prefer
   system frameworks; add a package only when it replaces substantial code
   and is maintained, after checking its latest release.
4. **Verify by running** at the level the tier needs, against isolated data
   ([Verification](references/verification.md)).
5. **Leave the project readable.** Update the architecture map, feature
   invariants, and decisions the change affected, in the owner's language,
   so the next person or agent, and the owner, can see what controls what.
6. **Report by level**: what ran, what only compiled, what remains
   unverified. Native behavior nobody exercised is unverified.

## Avoid

- Swift 5 language mode, `ObservableObject` with `@Published`, singletons
  and service locators in new code.
- Method swizzling, private API, and reflection hacks around
  `MenuBarExtra`.
- `SMLoginItemSetEnabled` and the archived LaunchAtLogin package.
- File or function length limits as a lint gate.
- `codesign --deep` on bundles with extensions or helpers.
- Homebrew's `--no-quarantine` (removed) and Control-click Open (no longer
  bypasses Gatekeeper) in install instructions.
- Restructuring an existing app toward these defaults while doing
  something else.
