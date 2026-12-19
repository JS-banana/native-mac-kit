# Project Setup

## Choose the Project System

| App shape | Project system | Notes |
|---|---|---|
| Window or menu bar app, may later gain a widget, helper, or command-line tool | Xcode project, one app target, synchronized folders | Default. Folders on disk are the source list, so new files need no project edit. |
| Tiny utility with no extension, and a wish to avoid an Xcode project | Swift package executable plus a bundle script | The script assembles the `.app`: binary, `Info.plist`, resources, signing. Extensions and App Intents metadata become hand work. |
| Generated projects (XcodeGen, Tuist) | Not needed | Synchronized folders removed the merge pain they solved. |

**Creating the Xcode project.** Xcode has no command-line template, so
either copy a known-good starter project or ask the user to create one once
(File → New → Project → macOS → App) and continue from there. Projects
created by Xcode 16 or later use synchronized folders; an older project's
groups convert with "Convert to Folder". Check with
`grep -c PBXFileSystemSynchronizedRootGroup <App>.xcodeproj/project.pbxproj`.

**Sandbox.** Xcode's macOS app template enables App Sandbox with read-only
access to user-selected files. Decide per target before writing features
([New app](new-app.md#3-check-capabilities-and-sandbox)); turning it off or
on later moves the app's data.

Add targets (widget, helper) only through Xcode or a starter that already
contains them; a hand-written target in `project.pbxproj` is the most
common way agents corrupt a project.

## Build Settings

Put shared settings in an `.xcconfig` so they are reviewable as text.

```
SWIFT_VERSION = 6.0
SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor   // Xcode's template default; test targets may stay nonisolated
SWIFT_APPROACHABLE_CONCURRENCY = YES
MACOSX_DEPLOYMENT_TARGET = 14.0             // @Observable needs macOS 14
```

Under Swift 6, `SWIFT_APPROACHABLE_CONCURRENCY` still supplies the default
for two upcoming features, including `NonisolatedNonsendingByDefault`: a
`nonisolated async` function then runs on its caller's actor. Work that must
leave the main actor is marked `@concurrent` or moved into an actor, and the
move is confirmed by measurement.

**Check what actually applies.** Settings stored in the project or target
override an `.xcconfig` at the same level, so an existing project may keep
`SWIFT_VERSION = 5.0` or automatic signing despite the config file. Confirm
the final values before relying on them:

```sh
xcodebuild -showBuildSettings -scheme <App> -configuration Release \
  | grep -E "SWIFT_VERSION|SWIFT_DEFAULT_ACTOR_ISOLATION|SWIFT_APPROACHABLE_CONCURRENCY|CODE_SIGN_(STYLE|IDENTITY)|ENABLE_APP_SANDBOX|ENABLE_HARDENED_RUNTIME"
```

Remove the conflicting values from the target's build settings in Xcode
rather than adding more overrides.

**SDK and system versions.** Record two numbers in AGENTS.md: the oldest
macOS the app runs on (`MACOSX_DEPLOYMENT_TARGET`) and the oldest SDK, that
is the Xcode version, it builds with. `#available` checks the running
system; it does not make an older SDK know a newer symbol, so a feature that
uses new SDK symbols raises the build requirement, and CI selects that
Xcode explicitly.

**Development identity.** The Debug configuration uses its own bundle
identifier (`<id>.dev`), display name (`<App> Dev`), and URL scheme, so it
has its own preferences, privacy grants, and login item, and links never
open the wrong copy. This does not isolate data the code addresses
explicitly (fixed store paths, shared defaults suites, keychain queries,
synced folders); derive those from the configuration too
([Data](data.md#where-it-lives)).

**Local signing.** A gitignored `Local.xcconfig`, pulled in with
`#include? "Local.xcconfig"`, holds the machine's signing identity and
anything personal. The committed config defaults to the self-signed
identity name ([Distribution](distribution.md)).

## Layout

```text
<App>/
  App/                 @main App, AppDelegate, AppModel (root @Observable)
  Features/<Name>/     Model/ Service/ UI/  (Settings/ when the feature has some)
  UI/                  shared components with one prefix, Tokens.swift, VisualEffectView.swift
  Platform/            wrappers for AppKit and system APIs: status item, permissions, login item
  Resources/           Assets.xcassets, Localizable.xcstrings
<App>Tests/            logic tests (Swift Testing)
docs/                  brief, ARCHITECTURE.md, design record, plans and decisions
```

- The entry is `@main struct <App>App: App` with
  `@NSApplicationDelegateAdaptor`; the delegate owns the status item,
  panels, and anything AppKit-shaped.
- The root model owns feature models; a view reads the feature model it
  needs from the environment rather than reaching through the root.
- `Platform/` never imports from `Features/`.
- `Model/` and `Service/` files do not import SwiftUI, AppKit, or Cocoa. A
  SwiftLint custom rule can enforce it (adapted from tinycast's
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
- User-facing text goes in a String Catalog (`Localizable.xcstrings`) from
  the start, using `String(localized:)` or SwiftUI's localized initializers.

## Tokens File

```swift
// UI/Tokens.swift: the only place views get spacing, radii, and fixed sizes.
import CoreGraphics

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
preferences shared beyond views), GRDB (SQLite). Check the latest release
before adding any package. SwiftUI-Introspect and similar escape hatches
only for a named gap that system APIs cannot close.

## Quality Gates

- **Format and lint**: Apple's swift-format ships with the toolchain
  (`swift format lint --strict --recursive <dir>`), or SwiftLint with the
  length rules (`file_length`, `function_body_length`, `type_body_length`,
  `line_length`, `cyclomatic_complexity`) disabled. Pin the tool version,
  for example with a small `BuildTools/Package.swift` that depends on it.
- **Tests**: Swift Testing for model, service, and migration logic. Screens
  are checked by rendering them ([Verification](verification.md)).
- **CI** on push and pull request, keeping each command's real exit status
  while showing only a summary:

  ```sh
  set -o pipefail
  # run <log> <command...>: keep the full log, print a summary, return the command's status
  run() {
    log="$1"; shift
    if "$@" > "$log" 2>&1; then rc=0; else rc=$?; fi
    { grep -E "error:|warning:|Test (Suite|Case).*(passed|failed)|\*\* .* \*\*" "$log" || true; } | tail -50
    return "$rc"
  }
  run test.log    xcodebuild test  -scheme <App> -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO
  run release.log xcodebuild build -scheme <App> -configuration Release -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO
  ```

  Checked under GitHub Actions' default `bash -eo pipefail` and under zsh:
  a quiet success passes, a failing build returns its own exit status. (Do
  not name the variable `status`; it is read-only in zsh.)
  The Release build catches strict-concurrency errors that Debug lets
  through. Select the Xcode version explicitly in the workflow and upload
  the logs as artifacts on failure. Runner labels change; see
  [Distribution](distribution.md#ci-release-outline).

## The Project's AGENTS.md

Short and specific to the app:

- Build, test, run, and release commands.
- Pointers to the brief, `docs/ARCHITECTURE.md`, and the design record.
- The rules that are not negotiable: data invariants, the signing
  identity, sandbox choices.
- A "read before you change" table pointing each area at its doc, with
  invariants at the top of each feature doc.
- A passing test does not prove a bug is fixed; reproduce the bug first.
