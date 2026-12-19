# Project Setup

## Choose the Project System

| App shape | Project system | Notes |
|---|---|---|
| Window or menu bar app, may later gain a widget, helper, or command-line tool | Xcode project, one app target, synchronized folders | Default. Folders on disk are the source list, so new files need no project edit. |
| Tiny utility with no extension, and a wish to avoid an Xcode project | Swift package executable plus a bundle script | The script assembles the `.app`: binary, `Info.plist`, resources, signing. Widgets and XPC services become hand work. |
| Generated projects (XcodeGen, Tuist) | Not needed | Synchronized folders removed the merge pain they solved. |

Creating the Xcode project: Xcode has no command-line template, so either
copy a known-good starter project or ask the user to create one once
(File → New → Project → macOS → App) and continue from there. Projects
created by Xcode 16 or later use synchronized folders by default; an older
project's groups convert with "Convert to Folder". Check with
`grep -c PBXFileSystemSynchronizedRootGroup <App>.xcodeproj/project.pbxproj`.

Add targets (widget, helper) only through Xcode or a starter that already
contains them; a hand-written target in `project.pbxproj` is the most
common way agents corrupt a project.

## Build Settings

Put shared settings in an `.xcconfig` so they are reviewable as text.

```
SWIFT_VERSION = 6.0
SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor   // app target; test targets may stay nonisolated
SWIFT_APPROACHABLE_CONCURRENCY = YES
MACOSX_DEPLOYMENT_TARGET = 14.0             // @Observable needs macOS 14
```

**Development identity.** The Debug configuration uses its own bundle
identifier (`<id>.dev`), display name (`<App> Dev`), and URL scheme. A
development run then never shares preferences, caches, privacy grants, the
login item, or data with the copy the user has installed.

**Local signing.** A gitignored `Local.xcconfig`, pulled in with
`#include? "Local.xcconfig"`, holds the machine's signing identity and
anything personal. The committed config defaults to the self-signed
identity name (see [Distribution](distribution.md)).

## Layout

```text
<App>/
  App/                 @main App, AppDelegate, AppModel (root @Observable)
  Features/<Name>/     Model/ Service/ UI/  (Settings/ when the feature has some)
  UI/                  shared components with one prefix, Tokens.swift, VisualEffectView.swift
  Platform/            wrappers for AppKit and system APIs: status item, permissions, login item
  Resources/           Assets.xcassets, Localizable.xcstrings
<App>Tests/            logic tests (Swift Testing)
```

- The entry is `@main struct <App>App: App` with
  `@NSApplicationDelegateAdaptor`; the delegate owns the status item,
  panels, and anything AppKit-shaped.
- `Platform/` never imports from `Features/`; features call platform
  wrappers, not the reverse.
- `Model/` and `Service/` files do not import SwiftUI, AppKit, or Cocoa.
  A SwiftLint custom rule can enforce it (adapted from tinycast's
  `.swiftlint.yml`):

  ```yaml
  custom_rules:
    model_purity:
      name: Model purity
      included:
        - '<App>/Features/.+/(Model|Service)/.*\.swift$'
      regex: '^\s*((@\w+(\([^)]*\))?|public|package|internal|fileprivate|private)\s+)*import\s+(\w+\s+)?(AppKit|SwiftUI|Cocoa)\b'
      excluded_match_kinds: [comment, doccomment, string]
      message: 'Keep UI imports out of models and services. Pass in the facts they need.'
      severity: error
  ```

- Directory names without spaces; agents quote paths poorly.

## Tokens File

```swift
// UI/Tokens.swift: the only place views get spacing, radii, and fixed sizes.
enum Space {
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 24
}

enum Radius {
    static let control: CGFloat = 6
    static let card: CGFloat = 10
}
```

The values are placeholders: take them from design-taste's foundations or
the project's design record. Colors come from the system (`.primary`,
`.secondary`, `Color.accentColor`, `NSColor.separatorColor`, materials), so
the file holds no palette unless the design record defines one. A value a
view needs and the file lacks is added to the file first.

## Dependencies

Start with none. These are maintained and widely used when a need appears:
Sparkle (updates), KeyboardShortcuts (user-set hotkeys), Defaults (typed
preferences shared beyond views). Check the latest release before adding
any package. SwiftUI-Introspect and similar escape hatches only for a named
gap that system APIs cannot close.

## Quality Gates

- **Format and lint**: Apple's swift-format ships with the toolchain
  (`swift format lint --strict --recursive <dir>`), or SwiftLint with the
  length rules (`file_length`, `function_body_length`, `type_body_length`,
  `line_length`, `cyclomatic_complexity`) disabled. Pin the tool version, for
  example with a small `BuildTools/Package.swift` that depends on it.
- **Tests**: Swift Testing for model and service logic. Screens are checked
  by rendering them (see [Verification](verification.md)), not by unit
  tests.
- **CI** on push and pull request:

  ```sh
  set -o pipefail
  xcodebuild test -scheme <App> -destination 'platform=macOS' \
    CODE_SIGNING_ALLOWED=NO | grep -E "error:|warning:|Test (Suite|Case).*(passed|failed)|\*\*" || true
  xcodebuild build -scheme <App> -configuration Release -destination 'platform=macOS' \
    CODE_SIGNING_ALLOWED=NO
  ```

  The Release build catches strict-concurrency errors that Debug lets
  through. Select the Xcode version explicitly in the workflow. Runner
  labels change; see [Distribution](distribution.md#ci-release-outline).
- Filter build output (as above, or with xcbeautify) so a failed build does
  not flood the agent's context.

## The Project's AGENTS.md

Keep it short and specific to the app:

- Build, test, run, and release commands.
- A map of the top-level folders and what belongs in each.
- The few rules that are not negotiable, such as data invariants and the
  signing identity.
- A "read before you change" table that points each area at its doc, and
  invariants written at the top of each feature doc.
- A reminder that a passing test does not prove a bug is fixed; reproduce
  the bug first.
