# Evidence

Unless a section gives a later date, checks used macOS 27.2, Xcode 27.3
(macOS 27.3 SDK) and each project's default branch on 2026-12-19.
Re-check rows marked **dated**
before relying on them for a release. Raw research notes live outside the
skill, in the repository's working documents.

**Strength**: **Apple** = Apple documentation, technote, SDK header, or
Xcode template. **Official docs** = the tool's own documentation (Sparkle,
Homebrew, GitHub). **Source** = read in the tool's source code. **Shared
n** = n mature projects follow it. **Single** = one project; a special case.
**Field** = third-party experiments or issue reports. **Observed** =
checked on this machine. **Constraint** = chosen by this skill for agents,
not industry practice. **Inference** = reasoning from the sources.
**Pending** = needs a test.

## Sample

Mature projects (stars, last commit) read for these rules: Stats (44.1k,
2026-12-18), Rectangle (30.5k), Ice (30.3k; no commits since 2025-09-20),
AeroSpace (24k), CodeEdit (23.2k), Maccy (22.7k), Pearcleaner (15.3k; on
hold), Loop (12.1k), NetNewsWire (10.6k), tinycast (10.6k), whatcable
(9.5k), DockDoor (6.7k), OnlySwitch (6.1k), Atoll (5.5k), macshot (4.6k),
Claude-Usage-Tracker (3.9k), MeetingBar, reminders-menubar. Menu bar and
integration counts come from a wider sample of 30 menu bar and utility
apps. Every mature app sampled ships with Developer ID or the App Store;
no-paid-account facts therefore rest on Apple documentation, tool sources,
smaller projects, and local tests. Community skills consulted: Apple's
Xcode skills, AvdLee, Dimillian, twostraws, bama.

## Situations and Records

| Rule | Basis | Strength |
|---|---|---|
| Safe baseline and write-path inventory before changing an existing app | A bundle identifier change does not redirect explicit paths, suites, App Groups, or keychain queries (Apple "Configuring app groups", TN3137); NetNewsWire `CLAUDE.md` ("a passing test does not prove a fix") | Apple + Single; Inference for the procedure |
| Architecture map with flows, state owners, stores, invariants | tinycast `docs/architecture.md` and feature docs with Invariants; NetNewsWire `Technotes/` | Shared 2 + Constraint (owner-readable, owner's language) |
| Change tiers and a short plan for complex changes | tinycast `migrations.md` and per-feature docs; derived from the risks in Data and Distribution | Constraint |
| Same-kind surfaces changed together | design-taste working method; general practice | Inference |
| Identity table per scheme; build only a development identity locally, then unregister it | tinycast `docs/development.md` (the dev channel keys every persisted thing, URL scheme, login item, and grant to its own bundle id); `RegisterWithLaunchServices` observed in an `xcodebuild` log; a takeover trial found a shared scheme whose Run used the installed identity | Single + Observed; Inference for the interference |
| Hosted tests: detect the test session, give each test its own defaults suite and temporary directory, stub external services | tinycast `TinycastApp.swift` (`XCTestConfigurationFilePath` starts a bare `NSApplication`) and `docs/testing.md` Isolation (`ScratchDefaults`, `ScratchDirectory`); NetNewsWire `RSCore/Platform.swift` `isRunningUnitTests`; a takeover trial met a variable set by every test action instead | Shared 2 |
| A saved check report tied to its sources may replace a rerun | takeover trial: a report with per-file hashes matched the current sources | Constraint |
| Inspect the installed copy: version, `DTXcode` and `DTSDKName`, each nested bundle's requirement and entitlements | `PlistBuddy`, `codesign -d -r-`, `codesign -d --entitlements -` run on an installed app and its `PlugIns` and `Helpers`; the trial found the release built with an older Xcode than local; `lsregister -u` removed both the app and its extension from `lsregister -dump` | Observed |
| Map placed in the project's existing docs; gap list ranked by harm, then debts; both given in the reply before anything is written | tinycast AGENTS.md "Read it before you" table pointing at its docs; two takeover trials (existing docs covered most of the map) | Single + Constraint |

## Project and Code

| Rule | Basis | Strength |
|---|---|---|
| Synchronized folders, one app target | Ice, CodeEdit, Loop, NetNewsWire, tinycast, macshot; tinycast dropped XcodeGen on 2026-12-18 | Shared 6 |
| Local packages or `Shared/` only for multi-target sharing | NetNewsWire `Modules/`, Loop `Shared/`, Stats frameworks for its widget | Shared 3 |
| Pure Swift package plus bundle script for tiny tools | codmate, whatcable, bama template, Dimillian `macos-spm-app-packaging` | Shared 2 + skills |
| macOS app template enables App Sandbox (user-selected files read-only) | Xcode 27.3 `macOS App Entitlements.xctemplate/TemplateInfo.plist` | Apple; Observed |
| Accessibility control of other apps is incompatible with the sandbox | Apple App Sandbox documentation; Apple DTS forum reply 794253 (via review) | Apple |
| Main-actor default isolation | Xcode 27.3 `App Base.xctemplate` sets `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`; Maccy app target | Apple + Single |
| Swift 6 language mode | Maccy (6.0), NetNewsWire (6.2, warnings as errors), tinycast (6, complete checking); Stats, Ice, CodeEdit, Loop still on 5 | Shared 3 |
| Approachable concurrency under Swift 6; `@concurrent` to leave the caller's actor | Xcode 27.3 `Swift.xcspec`: `SWIFT_APPROACHABLE_CONCURRENCY` is the default for `NonisolatedNonsendingByDefault` and `InferIsolatedConformances`; `@concurrent` typechecks with Swift 6 and main-actor isolation; Maccy enables it | Apple + Observed + Single |
| Project and target settings override an xcconfig at the same level; confirm with `-showBuildSettings` | Apple, "Configuring the build settings of a target" (via review) | Apple |
| `#available` does not let an older SDK compile new symbols; record minimum SDK separately | Swift language behavior; runner images default to Xcode 26.6 or 27.1 (via review) | Apple + Official docs |
| Do not name a shell variable `status` | zsh: "read-only variable: status"; the helper tested under zsh and `bash -eo pipefail` | Observed |
| Root `@Observable` model; views read feature models from the environment | Apple `swiftui-specialist` dataflow (prefer `@Observable`); tinycast AGENTS.md (views reach feature coordinators through the environment, not AppCore); Maccy uses `AppState.shared` instead | Apple + Single |
| No DI framework, no TCA | none of 6 mid-size apps use either | Shared 6 |
| Feature folders | CodeEdit `Features/`, tinycast `Features/<X>/{Model,Service,UI}` | Shared 2 |
| Model and service code free of UI imports, enforced by lint | tinycast `model_purity` custom rule | Single |
| Development identity with its own bundle id and URL scheme | tinycast (`Tinycast Dev.app`, `.dev`, `tinycast-dev://`) | Single |
| Central tokens file for spacing and radii | tinycast `DesignSystem/Theme.swift`, bama `UI/Grid.swift`; the six mid-size apps keep constants near use (Maccy `Popup.swift`) | Constraint |
| System semantic colors, no palette file | Maccy, Loop, Stats, Ice (0–2 color sets); CodeEdit one used custom color | Shared 5 |
| Prefixed shared component folder | Ice `UI/IceUI/`, CodeEdit `Features/CodeEditUI/`, Loop via its Luminare package | Shared 3 |
| Length rules off in lint | `.swiftlint.yml` of Stats, Ice, CodeEdit, Maccy, NetNewsWire | Shared 5 |
| Pin the formatter version | DockDoor `BuildTools/Package.swift` | Single |
| CI: tests with signing off, plus a Release build | macshot `tests.yml` ("catches strict-concurrency errors that Debug builds let through") | Single |
| CI helper keeps exit status | tested under `bash --noprofile --norc -eo pipefail`: quiet success returns 0, failure returns the build's status | Observed |
| Tests cover logic, not UI | all six; only Maccy and CodeEdit have UI test targets | Shared 6 |
| String Catalogs for text | `.xcstrings` in NetNewsWire, Pearcleaner, Rectangle, reminders-menubar, tinycast, DockDoor, Loop; Maccy, Stats, macshot, MeetingBar still on `.strings` | Shared 7 |
| Snippets compile | `swiftc -typecheck -swift-version 6` (macOS SDK 27.3) on render, materials wrapper, login item, permissions, widget reload; the reviewer re-checked with main-actor isolation and a macOS 14 target and found `Window(id:)` and a missing import, both fixed | Observed; not run |

## Data

| Rule | Basis | Strength |
|---|---|---|
| Settings in UserDefaults or Defaults | 10 of 13 apps; Defaults in Loop, DockDoor, MeetingBar, Maccy | Shared 10 |
| Versioned one-time settings migrations | Ice `MigrationManager`, Loop `DataPatcher`, reminders-menubar version key | Shared 3 |
| JSON with format version | DockDoor `formatVersion` | Single |
| Tolerant decoding only for regenerable data; user records kept raw or read-only | macshot `LenientDecoding.swift` drops bad history elements; a full save after a partial decode would delete user records (review round 2) | Single + Constraint |
| Never copy a live SQLite database; use the backup API or `VACUUM INTO` | SQLite "Write-Ahead Logging" and "Online Backup API" pages; reviewer test: copying the main file lost a committed row, the online backup kept it | Official docs + Field |
| GRDB `DatabaseMigrator`, never edit shipped migrations | CodeEdit `EditorStateRestoration.swift` | Single |
| SQLite for larger data | NetNewsWire (FMDB), CodeEdit (GRDB), tinycast (system SQLite), Stats (own store) | Shared 4 |
| SwiftData only with versioned schemas | Maccy uses SwiftData without a migration plan and `fatalError`s on open failure | Single (counter-example) + Inference |
| Delete and rebuild only regenerable stores | tinycast clipboard store (removes `-wal`, `-shm`); CodeEdit restoration database | Shared 2 |
| Keep precious data on failure; validate imports | Rectangle config import (symlink and writability checks, timestamped copy); macshot tolerant decoding | Shared 2 + Inference |
| Core Data and Realm absent | grep across 13 apps | Observed |
| `os.Logger` with subsystem and categories | NetNewsWire, CodeEdit, Ice, MeetingBar, DockDoor, macshot, tinycast | Shared 7 |
| Security-scoped bookmarks and the read-write user-selected entitlement for user-chosen folders in the sandbox | Apple App Sandbox file access documentation; Xcode template grants read-only | Apple + Observed |
| Existing Core Data store: read model versions, migration options, and history; back up with `replacePersistentStore` | macOS 27.3 SDK `NSPersistentStoreCoordinator.h` (`replacePersistentStoreAtURL:` honors SQLite locks and journals; the remote change notification covers other processes' writes) and `CoreDataErrors.h` (`NSPersistentStoreIncompatibleVersionHashError`); the Swift call typechecks with `swiftc -swift-version 6` | Apple; Observed |
| Several writers by design are recorded, not collapsed | takeover trial (an extension writing under a file lock, merged through persistent history) | Constraint |
| A sandboxed extension reads shared preferences only through an App Group suite | Apple, "Configuring app groups" | Apple |

## Windows

| Rule | Basis | Strength |
|---|---|---|
| `@main App` with `@NSApplicationDelegateAdaptor` | Ice, CodeEdit, Loop, Maccy | Shared 4 |
| `NSStatusItem` for anything beyond a plain menu | 25 of 30 menu bar apps; Maccy keeps a hidden `MenuBarExtra` only to satisfy SwiftUI | Shared 25/30 |
| Recompute status layout independently of refresh | SDK `NSStatusItem.h` (visibility can survive obstruction), `NSApplication.h`, `NSWindow.h`, [app activation](https://developer.apple.com/documentation/appkit/nsworkspace/didactivateapplicationnotification) and [occlusion changes](https://developer.apple.com/documentation/appkit/nswindow/didchangeocclusionstatenotification). Checked 2026-12-24. | Apple for signals, Inference for coalescing and recovery |
| `MenuBarExtra` limits | no open/close API (FB10185203, FB11984872, FB23963646, per MenuBarExtraAccess README); ClaudeBar migration notes | Field |
| `NSPanel` plus `NSHostingView` for panels | Maccy `FloatingPanel.swift`, Ice, Loop, Stats `PopupWindow` | Shared 4 |
| Reuse or rebuild popover content safely | [Showing a popover](https://developer.apple.com/documentation/appkit/nspopover/show%28relativeto%3Aof%3Apreferrededge%3A%29) requires a controller with a view. SDK `NSPopover.h` covers transient dismissal, delegate veto and close callbacks. Checked 2026-12-24. | Apple for preconditions, Inference for ownership |
| Panel style: non-activating, titled with hidden title bar | Maccy `FloatingPanel.swift` | Single |
| `LSUIElement` for menu-bar-only apps | 25 of 30 | Shared 25/30 |
| Local shortcuts in accessory apps | [Accessory policy](https://developer.apple.com/documentation/appkit/nsapplication/activationpolicy-swift.enum/accessory) and SDK `NSRunningApplication.h` describe the missing menu bar; SDK `NSWindow.h` covers `.nonactivatingPanel` and `canBecomeKey`. Checked 2026-12-24. | Apple for policy, Inference for bindings |
| Coordinate dismissal and activation | 10 of 30 switch policy. SDK `NSPopover.h` and [performClose(_:)](https://developer.apple.com/documentation/appkit/nspopover/performclose%28_%3A%29) cover refusal and forced closure. [Animation](https://developer.apple.com/documentation/appkit/nspopover/animates) is a hint. [Activation](https://developer.apple.com/documentation/appkit/nsapplication/activate%28%29) can fail. Checked 2026-12-24. | Shared 10/30 for policy, Apple for APIs, Inference for sequencing |
| Restore temporary Space changes | [CollectionBehavior](https://developer.apple.com/documentation/appkit/nswindow/collectionbehavior-swift.struct) describes the flags. Combining `.canJoinAllSpaces` and `.moveToActiveSpace` raised `NSInternalInconsistencyException` on macOS 27.2. Checked 2026-12-24. | Apple for flags, Observed for exception, Inference for restoration |
| Sheet actions and keyboard checks | [Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets) and [Alerts](https://developer.apple.com/design/human-interface-guidelines/alerts) describe dismissal and button roles. Checked 2026-12-24. | Apple for roles, Inference for trailing placement |
| Adapt to scroller preferences and keep content reachable | [Preferred style](https://developer.apple.com/documentation/appkit/nsscroller/preferredscrollerstyle), [scroll views](https://developer.apple.com/design/human-interface-guidelines/scroll-views), [hidden](https://developer.apple.com/documentation/swiftui/scrollindicatorvisibility/hidden) and [alternative scrolling when suppressed](https://developer.apple.com/documentation/swiftui/scrollindicatorvisibility/never), checked 2026-12-24 | Apple |
| Schedule display work by demand and power state | SDK `NSWorkspace.h` (paired sleep, screen and session events), `CGSession.h` (console status), [workspace notification center](https://developer.apple.com/documentation/appkit/nsworkspace/sessiondidresignactivenotification) and [window occlusion](https://developer.apple.com/documentation/appkit/nswindow/occlusionstate-swift.property), checked 2026-12-24 | Apple for signals, Inference for scheduling |
| Lock hints are optional and unsuitable for authorization | SDK `CGSession.h` does not document `CGSSessionScreenIsLocked`. Distributed notifications `com.apple.screenIsLocked` and `com.apple.screenIsUnlocked` are undocumented. Checked 2026-12-24. | Field, **dated** |
| `Settings` scene in apps with a Dock icon | SwiftUI's `Settings` scene is Apple's API for the app-menu Settings window; mid-size apps with custom needs use their own windows (CodeEdit, NetNewsWire) | Apple; a default |
| Avoid the `Settings` scene in menu-bar-only apps | 0 of 6 mid-size apps use it; steipete, "Showing Settings from macOS Menu Bar Items" (2025) | Shared 6 + Field; **dated** |
| `Window` scenes take a title | reviewer typecheck: `Window(id:)` fails, `Window("Settings", id:)` passes | Observed |
| One `NSVisualEffectView` wrapper | Ice, Maccy, Loop, CodeEdit | Shared 4 |
| Liquid Glass via system controls and `#available` branches | Maccy `Popup.swift`; Apple guide in Xcode's AdditionalDocumentation | Apple + Single |

## Integrations and Permissions

| Rule | Basis | Strength |
|---|---|---|
| `SMAppService.mainApp` directly | 17 of 30; LaunchAtLogin-Modern in 3 (last release 2023-12); old LaunchAtLogin archived 2024-06 | Shared 17/30 |
| KeyboardShortcuts for user-set hotkeys | 8 of 30 (3.1.0, 2026-09-11); Carbon `RegisterEventHotKey` in 7; `CGEventTap` in 9 | Shared 8/30 |
| Permission check, poll, deep link | `AXIsProcessTrusted` in 13 of 30; `CGPreflightScreenCaptureAccess` in 7; Ice `Permission.swift` | Shared 13/30 for checks; Single for the full flow |
| Per-app Accessibility on macOS 27.3; its keys need the 27.3 SDK to build | SDK header `AXUIElement.h`: `kAXTrustedCheckOptionTargetBundleIdentifier`, `kAXTrustedCheckTargetAllApplications`, "the result is advisory", `kAXErrorAPIDisabled`; Apple developer news | Apple; Observed; **dated** |
| Swift 6 rejects `kAXTrustedCheckOptionPrompt` | `swiftc -swift-version 6`: "reference to var 'kAXTrustedCheckOptionPrompt' is not concurrency-safe" | Observed |
| Grants follow the designated requirement | Apple TN3127, TN2206; a self-signed build's requirement observed as `identifier ... and certificate leaf = H"..."`, an ad-hoc build's as `cdhash H"..."` | Apple + Observed |
| Two keychain models; the data protection keychain needs access-group entitlements | Apple TN3137 (read by the reviewer; the page needs JavaScript) | Apple |
| `tccutil reset` after an identity change | macshot README | Single |
| Heavy frameworks in helpers when measured cost justifies it | tinycast helpers, macshot OCR XPC, Pearcleaner Sentinel (~2 MB) | Shared 3 + Inference for the threshold |

## Apple Capabilities

| Rule | Basis | Strength |
|---|---|---|
| Free accounts lack iCloud, push, Sign in with Apple, time-sensitive notifications, Associated Domains | Apple capability table and membership comparison | Apple; **dated** |
| EventKit access levels and keys | Apple "Accessing the event store"; SDK `EKEventStore.h` | Apple |
| Calendars entitlement for sandboxed or hardened-runtime targets; the same for Contacts, Location, Photos | Apple entitlement pages; Apple "Configuring the hardened runtime" | Apple |
| Write-only EventKit access cannot read events back; new items lack an identifier until saved | SDK `EKEvent.h`, `EKCalendarItem.h`; Apple "Accessing the event store" (via review) | Apple |
| A missing usage string returns denied without a prompt | crumble PR #3, quicksnap #4 | Field |
| Reminders and calendar apps keep old and new keys with `#available` | reminders-menubar `RemindersService.swift`, MeetingBar `EventKitEventStore.swift` | Shared 2 |
| Idempotent full-access sync; pending records instead of retries for write-only | general sync practice | Inference |
| Widget intents belong to both the app and the extension targets | Apple "Adding interactivity to widgets and Live Activities" (via review) | Apple |
| Local notifications under ad-hoc signing | burnrate PR #98 (identifier must match), orca PR #12210 (works), t3code PR #44258 (not allowed, macOS 26.6.2) | Field; conflicting |
| App Intents need Xcode-built metadata | deansasek/library #363, marspater/NewsApp-macOS #748 | Field |
| Extensions must be sandboxed | Apple forum 718589 (pluginkit rejects unsandboxed Finder Sync and Quick Look); rmount #61 on macOS 26 | Field |
| Safari ignores unsigned extensions | Apple "Running your Safari web extension" | Apple |
| URL input is untrusted | Apple "Defining a custom URL scheme for your app" | Apple |
| Apple Events entitlement only under the hardened runtime | Apple entitlement page | Apple |

## Widgets

| Rule | Basis | Strength |
|---|---|---|
| Mature widget apps use Developer ID | Stats (notarytool in CI), whatcable, Claude-Usage-Tracker; OnlySwitch not confirmed | Shared 3; **dated** |
| ad-hoc and self-signed extensions purged by `chronod` | macterm PR #445, vibes PR #41, MenuBarHome PR #460 (macOS 27.2.1), ai-usage-widget README (macOS 26) | Field; **dated** |
| ad-hoc widget observed working | an ad-hoc-signed DMG build on macOS 27.2; west-time-and-timer release notes | Field; conflicts with the row above |
| Free-path result | the test in [Widgets](widgets.md#free-path-test) | **Pending** |
| Widget extensions are sandboxed | Xcode 27.3 `Widget Extension.xctemplate` sets `ENABLE_APP_SANDBOX = YES` | Apple; Observed |
| App Group naming and Team ID check | Apple, "Configuring app groups" | Apple |
| Container access protection since macOS 14 | Apple, "Accessing files from the macOS App Sandbox" | Apple |
| Refresh budget, entry spacing, exemptions | Apple, "Keeping a widget up to date" | Apple |
| Sample data only for gallery previews | Apple `getSnapshot(in:completion:)` (`context.isPreview`) | Apple |
| Interactive widgets via App Intents, `perform()` in the extension | Apple, "Adding interactivity to widgets and Live Activities" | Apple |
| Check placements before reloading | Stats `Kit/helpers.swift`; Apple sample | Apple + Single |
| At most one reload a minute | Claude-Usage-Tracker throttles to 60 s | Single + Constraint |
| Home-relative read-only exception for host-written files | Claude-Usage-Tracker `WidgetSnapshotService` | Single |
| Version mismatch hides widgets | Stats issue #3342 | Single |
| Per-second timelines burn CPU | Stats issue #3604 | Single |
| Stale extension after update; `pluginkit -a` re-registration | whatcable `App.swift`, issues #218 and #262; observed on an ad-hoc build | Single + Field |

## Distribution

| Rule | Basis | Strength |
|---|---|---|
| Ad-hoc requirement is the code hash | Apple TN3127; observed `designated => cdhash` | Apple + Observed |
| Self-signed keeps grants across builds | Apple TN2206; observed requirement naming the certificate leaf; tinycast `docs/signing.md`; yabai wiki | Apple + Observed + Shared 2 |
| Self-signed recipe: system LibreSSL works; Homebrew OpenSSL needs `-legacy`; identity shows `CSSMERR_TP_NOT_TRUSTED`; `find-identity -v` hides it | throwaway-keychain test: LibreSSL 3.3.6 import succeeded; OpenSSL 4.1.1 failed with "MAC verification failed" until `-legacy`; `codesign` signed with the untrusted identity | Observed |
| `security import -A` grants every app access | `security help import`; Apple Security source (via review) | Apple |
| Control-click no longer bypasses Gatekeeper | Apple developer news (macOS 15); Apple support 102445 | Apple; **dated** |
| Notarization needs Developer ID | Apple, "Notarizing macOS software before distribution" | Apple |
| App Groups unreliable without a Team ID | Apple "Configuring app groups"; forum 721701 (Quinn); MenuBarHome PR #460 (`Code=513`) | Apple + Field |
| Import the identity before an archive that signs | GitHub "Signing Xcode applications"; Apple "Creating distribution-signed code for the Mac" | Official docs + Apple |
| Library validation: Apple-signed or same Team ID | Apple `disable-library-validation` entitlement page; Sparkle documentation | Apple + Official docs |
| Sparkle EdDSA, keys, `generate_appcast`, `--ed-key-file -` | sparkle-project.org documentation and 2.2.2 notes | Official docs |
| Sparkle accepts EdDSA or a code-signature match; clears quarantine | Sparkle 2.11.0 `SUUpdateValidator.m`, `SUCodeSigningVerifier.m`, `SUPlainInstaller`; discussion #2964 | Source |
| Key rotation possible with a stable self-signed certificate, unless `SUVerifyUpdateBeforeExtraction` is on (its fallback needs Developer ID) | Sparkle 2.11.0 `SUUpdateValidator.m`; Sparkle customization docs | Source; **Pending** in practice |
| Drafts are not "latest"; test updates with a test feed before publishing | GitHub REST "Get the latest release" (via review) | Official docs |
| `sign_update` only prints a signature | Sparkle `sign_update/main.swift` (via review) | Source |
| Sandboxed Sparkle needs the installer launcher, mach-lookup, and the downloader service without the network entitlement | Sparkle sandboxing guide | Official docs |
| Sparkle in 4 of 6 mid-size apps; also macshot, DockDoor, Atoll, Rectangle | dependency files | Shared |
| Homebrew: official casks failing Gatekeeper disabled 2026-09-01; `--no-quarantine` unavailable since 6.0; taps unchecked; full-name install; `postflight_steps`; Ruby `postflight` deprecated in 7.0 | brew.sh 5.0, 6.0, 7.0 posts; PR #23363; discussion #6482; Taps docs; AeroSpace cask | Official docs; **dated** |
| Runner labels, dates, and plan limits | actions/runner-images README, issue #15456; GitHub Actions limits | Official docs; **dated** |

## Native previews and motion

Checked 2026-12-20 on macOS 27.2, Xcode 27.3 and macOS SDK 27.3.
The example dimensions are choices for comparing candidates.

| Rule | Basis | Strength |
|---|---|---|
| Choose preview fidelity by question. Reuse an existing plan and keep editable inputs, replay steps and observed results separate. | [Xcode previews](https://developer.apple.com/documentation/xcode/previewing-your-apps-interface-in-xcode) and the isolation and verification practices above. A drawing cannot exercise the target's window lifecycle or input. | Apple for previews, Constraint for workflow |
| Compare icons offscreen at small sizes, including a template beside text | [App icons](https://developer.apple.com/design/human-interface-guidelines/app-icons), [template images](https://developer.apple.com/documentation/appkit/nsimage/istemplate), SDK `NSBitmapImageRep.h`, `NSGraphicsContext.h` and `NSGraphics.h`. Ran [preview-icons.swift](../scripts/preview-icons.swift) with one and three PNG/SVG pairs. Checked 2× dimensions, tint, cutouts and refusal to overwrite. | Apple + Observed, Constraint for fixtures |
| Check the real item, its display and neighbors before claiming visibility or stability | SDK `NSStatusItem.h` documents that an obscured item can still report visible. [The menu bar](https://developer.apple.com/design/human-interface-guidelines/the-menu-bar) and [applicationIconImage](https://developer.apple.com/documentation/appkit/nsapplication/applicationiconimage). A separate process demonstrated temporary menu and Dock images, including an item initially hidden by overflow. | Apple + Observed, Inference for recapture, Constraint for isolation and privacy |
| Verify SwiftUI and AppKit paths with reduced motion | [Motion](https://developer.apple.com/design/human-interface-guidelines/motion), [accessibilityReduceMotion](https://developer.apple.com/documentation/swiftui/environmentvalues/accessibilityreducemotion), [accessibilityDisplayShouldReduceMotion](https://developer.apple.com/documentation/appkit/nsworkspace/accessibilitydisplayshouldreducemotion). Confirmed in the SwiftUICore interface and SDK `NSAccessibility.h`. | Apple, Constraint for matching fixtures |
| Use input appropriate to the behavior, capture the transition and check consecutive frames, interruption and idle cost separately | Local `screencapture` help for window and video options. Reviewed an existing 60 fps design movie frame by frame. [Energy Efficiency Guide](https://developer.apple.com/library/archive/documentation/Performance/Conceptual/power_efficiency_guidelines_osx/Timers.html) on wakeups. The movie does not measure app performance. | Apple + Observed, Constraint for verification |
| Compare key and inactive states, test scrolling, window handoff and power transitions | [Window evidence](#windows), [Windows HIG](https://developer.apple.com/design/human-interface-guidelines/windows) (subdued inactive window appearance) and [Increase Contrast](https://developer.apple.com/design/human-interface-guidelines/color#Best-practices), checked 2026-12-24. A snapshot cannot establish focus, input or scheduling. | Apple for appearance, Constraint for verification |

## Tooling

| Rule | Basis | Strength |
|---|---|---|
| Apple skills ship with Xcode 27; export command | WWDC26 "What's new in SwiftUI" (via review); `xcrun agent skills export --help` in Xcode 27.3 | Apple; Observed |
| Apple's export includes `app-intents-specialist`, `building-document-based-swiftui-applications`, and `xctrace` | `xcrun agent skills export` output, Xcode 27.3 | Observed; **dated** |
| `xcrun mcpbridge` needs Xcode with the project open; `xcrun mcp-server` adds a headless preview with admin-approved setup | Apple "Giving external agents access to Xcode"; `xcrun mcp-server --help` in Xcode 27.3 | Apple; Observed |
| Snapshot mode with fixture store, light and dark, `screencapture -l` | bama `new-mac-app/template/.../Snapshot.swift` | Single + skill |
| swift-snapshot-testing limits on macOS | its source (`#if os(iOS) || os(tvOS)` for SwiftUI), issues #305, #428 | Source |
| Peekaboo | openclaw/Peekaboo 4.9.x (2026-12) | Official repo |
| Codex shows agents only skill names, not descriptions | `codex debug prompt-input` with codex-cli 0.177.4 | Observed; **dated** |

## Not Adopted

| Proposal | Why not |
|---|---|
| XcodeGen or Tuist as the default | synchronized folders solve the merge problem; tinycast removed XcodeGen |
| A 250-line file limit in lint | mature projects disable length rules |
| A shared remote UI component package | apps differ in theme; components are copied into each project instead |
| Periphery as a required gate | open-source repository archived in 2026; now a commercial product, free for personal use; optional |
| swift-snapshot-testing as the visual check | see Tooling above |
| `find-identity -v` to confirm the self-signed identity | hides untrusted identities, which is every self-signed one |
