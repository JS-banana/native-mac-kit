---
name: native-mac-app
description: >
  Set up, structure, verify, and ship native macOS apps in Swift, SwiftUI,
  and AppKit: new apps, project layout, state and concurrency, windows,
  menu bar items, settings, desktop widgets, system integrations (launch
  at login, hotkeys, permissions), offscreen UI checks, signing without a
  paid developer account, Sparkle updates, and GitHub releases. Use when
  creating or changing a Mac app, e.g. "做个菜单栏小工具", "加桌面小组件",
  "开机自启", "怎么签名发布", "加自动更新". Not for iOS-only apps,
  Electron or Tauri, or visual taste alone (design-taste).
license: MIT
---

# Native Mac App

An agent building a Mac app tends to reinvent the same decisions every
time: how the project is laid out, how the menu bar and settings work, how
to check the UI without a person, and how to sign, update, and release.
This skill makes those decisions once, from Apple's documentation and the
practice shared by mature open-source Mac apps, including the path without
the paid Apple Developer Program.

## What Lives Elsewhere

Load these when they are installed instead of restating them:

- **SwiftUI idioms and performance**: Apple's `swiftui-specialist`, shipped
  with Xcode 26.3 and later. Export Apple's skills with
  `xcrun agent skills export --output-dir <skills dir> --replace-existing`
  and export again after each Xcode update. Fall back to AvdLee's SwiftUI
  skill.
- **Swift concurrency errors**: AvdLee's Swift Concurrency skill.
- **Visual quality** (spacing values, hierarchy, themes, reviews):
  design-taste.
- **API facts**: the current SDK headers, Xcode's documentation search, or
  developer.apple.com pages (sosumi.ai serves them as Markdown). Never rely
  on remembered APIs.

## Rule Strength

Every default below comes from Apple documentation or from practice shared
by several mature open-source Mac apps. [Evidence](references/evidence.md)
lists the sources, how many projects follow each rule, and when it was
checked. Precedence: the project's own AGENTS.md and design record, then
Apple documentation, then shared practice, then one project's special case.
When the project disagrees with a default, follow the project and say so.
Signing, Gatekeeper, and widget behavior change between macOS releases;
re-check anything the evidence marks as dated before a release depends on
it.

## First, Name the Shape

Settle four facts from the request and the repository before writing code.
Ask only for what cannot be inferred.

1. **Surfaces**: main window, menu bar item, desktop widget, helper process,
   command-line tool.
2. **Distribution**: this Mac only, public without a paid account, or
   Developer ID (paid).
3. **Permissions**: Accessibility, Screen Recording, Input Monitoring,
   Calendars or Reminders, and so on.
4. **Data**: where user data lives, and whether it is the user's real data.

Then read only the references the task needs:

| Task | Read |
|---|---|
| New app, restructuring, build settings, CI checks | [Project setup](references/project-setup.md) |
| Windows, menu bar item, settings, Dock behavior, materials | [Windows and menu bar](references/windows-and-menu-bar.md) |
| Launch at login, hotkeys, preferences, permissions, helpers | [System integrations](references/system-integrations.md) |
| Desktop widgets | [Widgets](references/widgets.md) |
| Signing, updates, releases, Homebrew | [Distribution](references/distribution.md) |
| Proving a change works | [Verification](references/verification.md) |

## Defaults

**Project and code**

- One app target in an Xcode project with synchronized folders, so adding a
  file never touches `project.pbxproj`; never hand-edit it to add sources.
  Add local Swift packages or a `Shared/` folder only when a second target
  (widget, helper, command-line tool) shares code. A tiny utility with no
  extension may instead be a pure Swift package plus a bundle script.
- Swift 6 language mode, with main-actor default isolation and approachable
  concurrency on the app target.
- One `@MainActor @Observable` root model injected with `.environment`;
  feature models hang off it. No dependency-injection framework, no TCA, no
  `ObservableObject` in new code, no `static shared` beyond the app entry.
- Feature folders (`Features/<Name>/`), a `UI/` folder for shared
  components, and a `Platform/` folder that wraps AppKit and system APIs.
  Model and service files do not import SwiftUI or AppKit, so logic is
  testable without a window.

**Windows**

- Menu bar item: `NSStatusItem` with an `NSPanel` or `NSPopover` owned by
  the app delegate. `MenuBarExtra(.menu)` only for a plain menu of actions.
- A menu-bar-only app sets `LSUIElement` and switches to the regular
  activation policy only while one of its windows is open.
- Settings: the SwiftUI `Settings` scene in an app with a Dock icon; a
  window the app manages itself in a menu-bar-only app.

**Look**

- System semantic colors and materials; a custom palette only when the
  design record defines one.
- Spacing, radii, and fixed sizes live in one small tokens file, and views
  use it instead of literal numbers. Mature human-maintained apps keep such
  constants near their use; the central file is a deliberate constraint for
  agents, which otherwise invent new values in every view.
- Shared components live in `UI/` under one name prefix, including a single
  `NSVisualEffectView` wrapper.

**Integrations**

- Launch at login with `SMAppService.mainApp`; user-set global hotkeys with
  KeyboardShortcuts; preferences in `@AppStorage`, or Defaults when model
  code or several processes share them.
- Permissions: explain why, check, deep-link to System Settings, and poll
  until granted.
- Occasionally used heavy frameworks (Vision, PDFKit, Core ML) run in a
  helper process so the resident app stays small.

**Shipping**

- Sign every build that will be updated with one stable identity: a
  self-signed certificate without a paid account, Developer ID with one.
  Ad-hoc signatures make macOS forget privacy grants and keychain access
  on every update.
- In-app updates through Sparkle 2 with an EdDSA key whose private half
  lives only in CI secrets and one offline backup.
- CI on every push builds, runs logic tests, and builds Release with
  signing disabled; releases come from tags.

## Hard Limits Without a Paid Account

Say these before building anything that depends on them, and offer the
alternative:

- No iCloud (CloudKit, documents, key-value store), push notifications,
  Sign in with Apple, or notarization. Sync through files, a folder the user
  picks, or a server the user controls.
- App Groups are unreliable in distributed builds, which carry no Team ID;
  do not design data sharing around them.
- Public downloads show Gatekeeper's warning. The user opens the app once
  through System Settings → Privacy & Security → Open Anyway; the README
  says so.
- Desktop widgets are unresolved; read [Widgets](references/widgets.md)
  before promising one.

## Working Method

1. **Read what exists.** The project's AGENTS.md, design record, structure,
   and recent changes come first; extend its patterns rather than adding a
   second way to do the same thing.
2. **Decide the shape**, then load only the references above that apply.
   Record decisions that will outlive the task once, in the project's
   AGENTS.md or docs.
3. **Build through the defaults.** Prefer system frameworks. Add a package
   only when it replaces substantial code and is actively maintained; check
   its latest release first.
4. **Verify by running.** Build, run logic tests, render changed screens
   offscreen in light and dark, and exercise the real app under its
   development identity whenever behavior depends on the system (menu bar,
   permissions, widgets, updates). See [Verification](references/verification.md).
5. **Report by level.** Say what ran, what only compiled, and what remains
   unverified. Native behavior nobody exercised is unverified, whatever the
   code review concluded.

## Avoid

Patterns that mature Mac apps still carry but new code should not copy:

- Swift 5 language mode; `ObservableObject` with `@Published`; singletons
  and service locators.
- Method swizzling, private API, and reflection hacks to control
  `MenuBarExtra`.
- `SMLoginItemSetEnabled` and the archived LaunchAtLogin package.
- File or function length limits as a lint gate; mature projects turn them
  off.
- `codesign --deep` on bundles with extensions or helpers.
- Telling users to install with Homebrew's `--no-quarantine` (removed) or
  to Control-click Open (no longer bypasses Gatekeeper).
