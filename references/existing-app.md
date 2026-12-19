# Existing App

An app someone already uses holds two things an agent can break without
noticing: behavior the owner relies on, and data the owner cannot recreate.
Understand both before changing code.

## Take Over: Safe Baseline

Read before running anything that can execute app code, and count a build as
running something:

1. **Read the project's own records**: AGENTS.md, docs, release notes,
   plans and handoff notes, and saved check reports. They may already hold
   most of the map, and their rules take precedence over this skill's
   defaults.
2. **Map the identities**: for each shared scheme, the configuration its
   Run, Test, and Profile actions use, and that configuration's bundle
   identifier, URL scheme, and store root. Flag any action that runs with
   the identity users have installed; it opens real data.
3. **Find every place the app writes**: databases and files (search for
   `applicationSupportDirectory`, `FileManager`, store URLs) and the lock,
   token, and log files beside them; `UserDefaults` and `@AppStorage` keys
   and suites; App Group containers; keychain items; caches; saved window
   state; login items; URL schemes; network accounts; and external services
   such as Calendar or Reminders, including links or identifiers the app
   writes into them, which become a contract. For a Core Data, SwiftData, or
   SQLite store, also read
   [Data](data.md#an-existing-core-data-or-swiftdata-store).
4. **Find what runs app code**: work at launch (migrations, session or lock
   files, ending other processes), test targets hosted in the app
   (`TEST_HOST`, UI tests), build phase scripts, and schemes' launch
   arguments. Building runs too: Xcode registers each built app with
   LaunchServices, so a build carrying the installed app's identity can
   interfere with its links and extensions. Build only a development
   identity locally, into a temporary `-derivedDataPath`, and unregister the
   result afterwards with `lsregister -u <path>.app` (in
   `/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/`);
   `lsregister -dump | grep <path>` then finds neither the app nor its
   extensions.
5. **Prove isolation**: a development run must not open the user's real
   data. A different bundle identifier alone does not isolate explicit
   paths, shared suites, keychain queries, synced folders, or external
   services. Hosted tests are isolated only when the host detects the test
   session (`XCTestConfigurationFilePath` in its environment, or a variable
   every test action sets) and skips app startup, each test uses its own
   `UserDefaults(suiteName:)` and temporary directory, and external services
   are stubs. When a path cannot be redirected, verify that code by reading
   and by tests that do not touch it.
6. **Record the baseline**: build the development identity and run the
   tests proven isolated, with the project's own commands, skipping any that
   would build the installed identity or touch real data (record those as
   gaps). A saved check report that names the sources it covered (a commit
   or file hashes) and still matches every file that is built can stand in
   for a rerun; say which toolchain it ran on. A failing build or test is a
   recorded fact, not a stop sign; when the task is to fix it, that failure
   is the starting point. Stop only when continuing could touch real data,
   an external account, or the installed copy.
7. **Note how the installed copy was built**: from its `Info.plist`
   (`/usr/libexec/PlistBuddy -c 'Print <key>'`), the version
   (`CFBundleShortVersionString`, `CFBundleVersion`) and toolchain
   (`DTXcode`, `DTSDKName`), compared with the local Xcode and CI's; then,
   for the app and each bundle in `Contents/PlugIns` and `Contents/Helpers`,
   the signature and entitlements (`codesign -d -r-` and
   `codesign -d --entitlements -`), and the update feed. A requirement that
   names a `cdhash` means ad-hoc signing, so privacy grants and keychain
   access can break on every update
   ([Distribution](distribution.md#signature-facts)).

## What a Takeover Produces

1. **The architecture map**, below.
2. **A gap list**, most harmful first. Each item gives what was found, the
   evidence (a file and line, or a command and its output), whether it was
   read or inferred, the harm, and a direction for a separate change. Harm
   means losing or corrupting user data, a development or test run opening
   real data, privacy grants or keychain access lost after an update,
   crashes, security exposure, or a release built with a different toolchain
   from the one used to verify it. Lesser findings follow as debts:
   unbounded growth, a boundary the project itself marks unverified, or a
   risk guarded only by a written rule. A difference from this skill's
   defaults, such as an `ObservableObject` or a singleton, is neither.

Give both in the reply first. A request to understand an app is read-only:
write the map or change the project's docs only when the owner agrees.
Follow the app's existing patterns even where they differ from this skill's
defaults; fix a harmful one only as its own change. Each later change is
classified with the [change tiers](../SKILL.md#change-tiers).

## The Architecture Map

A short, factual map with file links, in the owner's language, for a reader
who does not know Swift. Put it where the project keeps such facts: link the
sections its docs already cover, and write the missing ones into the doc
that owns the topic or, when no doc does, into `docs/ARCHITECTURE.md`. The
project's AGENTS.md points to wherever the map lives.

- **What the app does**: surfaces (window, menu bar, widget, helpers) and
  the main user flows, one line each.
- **How a flow runs**: for each main flow, the path from the user's action
  to the view, the model that owns the state, the service that does the
  work, the store it writes, and any side effect (notification, widget
  reload, sync).
- **Where state lives**: the owner of each piece of state (a root model,
  feature models, singletons, `@AppStorage`), as the app actually has it.
- **Data**: each store, its format, location, and schema version; every
  process that writes it and how those writes are coordinated; whether it is
  precious or regenerable.
- **System pieces**: permissions, entitlements, sandbox, helpers,
  extensions, signing, and updates.
- **Invariants**: rules that must keep holding, each with the code or test
  that enforces it ("a task is never deleted, only tombstoned").
- **Risks and debts**: the gap list, or a link to it.

Trace flows by following the user's action through the code, not by reading
folders top-down. Mark anything inferred rather than read as such. Update
the map whenever a change alters a flow, a store, or an invariant.

## Add a Surface

Adding a menu bar item, widget, helper, or settings window to an existing
app touches more than the new view:

- **Project**: a new target is created through Xcode or copied from a
  known-good project, never hand-written into `project.pbxproj`. Shared code
  moves to a local package or `Shared/` folder.
- **State**: the new surface reads the existing owner of the data; it does
  not get a second copy of business state.
- **Lifecycle**: anything the surface needs at launch (hotkeys, timers,
  observers) registers in the app delegate, not in a view, so it works when
  the app starts without that view.
- **Signing and entitlements**: the new target's sandbox and entitlements,
  signed inside out ([Distribution](distribution.md#sign-the-bundle)).
- **Data**: how the new process reads the data, and whether it ever writes
  ([Widgets](widgets.md#data-the-widget-can-read), [Data](data.md)).
- **Release and verification**: new checks for the surface, including an
  in-place update from the previous version.
- **Records**: the architecture map gains the surface and its flows.

## Late Requirement Changes

Before editing, list everything the change reaches:

1. **Every surface of the same kind**: all places showing or editing the
   affected data (window, menu bar panel, widget, notifications, exports,
   settings). Change them together or state why not.
2. **Stored data**: existing records and settings in the old shape; how
   they migrate; what an older version does if the user downgrades.
3. **Invariants**: which ones change, which must keep holding; update the
   map and the tests that enforce them.
4. **External side effects**: synced calendars or reminders, files the user
   sees, URL scheme contracts, widget timelines.
5. **Users mid-upgrade**: the app and its widget or helper may briefly run
   different versions; keep formats readable by both, or version them.

Then plan, build, and verify as a compatibility-affecting change, and record
the decision and its reason in the project's docs.

## Slow or Misbehaving Apps

Measure before changing code: reproduce, then use Instruments or `xctrace`
(Apple's `xctrace` skill covers triage) to find where time goes. Common
causes in Mac utilities: timers firing while idle, redrawing a status item
or widget too often, file or network work on the main actor, and unbounded
growth of in-memory history or append-only files. Verify the fix with the
same measurement
([Verification](verification.md#performance-and-idle-cost)).