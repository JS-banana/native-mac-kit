# Existing App

An app someone already uses holds two things an agent can break without
noticing: behavior the owner relies on, and data the owner cannot recreate.
Understand both before changing code.

## Take Over: Safe Baseline

Do these before the first edit, and stop to report if any fails:

1. **Build and test** with the project's own commands; record the result
   as the baseline so later failures are attributable.
2. **Find every place the app writes**: databases and files (search for
   `applicationSupportDirectory`, `FileManager`, store URLs),
   `UserDefaults` suites, App Group containers, keychain items, caches,
   login items, URL schemes, network accounts, and external services such
   as Calendar or Reminders.
3. **Prove isolation before running anything**: a development build must
   not open the user's real data. A different bundle identifier alone does
   not isolate explicit paths, shared suites, keychain queries, or synced
   folders. When a path cannot be redirected, do not run that code; read it.
4. **Note the signing and release setup**: identity, entitlements, sandbox
   per target, update feed, and how the installed copy was built.

## The Architecture Map

Write or refresh `docs/ARCHITECTURE.md` in the owner's language, for a
reader who does not know Swift. Keep it short and factual, with file links:

- **What the app does**: surfaces (window, menu bar, widget, helpers) and
  the main user flows, one line each.
- **How a flow runs**: for each main flow, the path from the user's action
  to the view, the model that owns the state, the service that does the
  work, the store it writes, and any side effect (notification, widget
  reload, sync).
- **Where state lives**: the root model, feature models, and which one
  owns each piece of data.
- **Data**: each store, its format, owner, location, and schema version;
  what is precious and what is regenerable.
- **System pieces**: permissions, entitlements, sandbox, helpers,
  extensions, signing, and updates.
- **Invariants**: rules that must keep holding, each with the code or test
  that enforces it ("a task is never deleted, only tombstoned").
- **Risks and debts**: what is fragile or unverified.

Trace flows by following the user's action through the code, not by
reading folders top-down. Mark anything inferred rather than read as such.
Update the map whenever a change alters a flow, a store, or an invariant.

## Classify the Change

| Tier | Signs | Before code |
|---|---|---|
| Simple | One surface; existing patterns; no new stored data, permission, target, process, or release change | Read the flow in the map |
| Complex | New or changed stored format; new permission or Apple framework; new target or surface; background work; cross-process data; signing or release change | A short plan in docs: what the user sees, entry points touched, data and migration, invariants, verification |
| Compatibility-affecting | Touches data, settings, or behavior users already have | The plan, plus an upgrade test from the last public version |

Follow the app's existing patterns even where they differ from this skill's
defaults. If a pattern is harmful (data loss, crashes, security), report it
with evidence and propose a separate change.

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

Then plan, build, and verify as a compatibility-affecting change, and
record the decision and its reason in the project's docs.

## Slow or Misbehaving Apps

Measure before changing code: reproduce, then use Instruments or
`xctrace` (Apple's `xctrace` skill covers triage) to find where time goes.
Common causes in Mac utilities: timers firing while idle, redrawing a status
item or widget too often, file or network work on the main actor, and
unbounded growth of in-memory history. Verify the fix with the same
measurement ([Verification](verification.md#performance-and-idle-cost)).
