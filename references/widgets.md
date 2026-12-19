# Widgets

## Status Without a Paid Account (checked 2026-12-19)

- The mature open-source apps with macOS widgets that were checked (Stats,
  whatcable, Claude-Usage-Tracker) sign with Developer ID; OnlySwitch's
  signing was not confirmed.
- Several small projects report the system's `chronod` purging widget
  extensions that are ad-hoc or self-signed ("purging instead because we
  shouldn't cache it"), including one test on macOS 27.2.1. One README says
  macOS 26 rejects widgets without an Apple-issued certificate.
- Against that, an ad-hoc-signed app distributed as a DMG has been observed
  showing its widgets on macOS 27.2, and one small project claims the same.
  The conditions that separate the outcomes are unknown.

So: Developer ID is the known path; the free path is unverified. Before
promising a widget without a paid account, run the test below on the macOS
version that matters and record the result in
[Evidence](evidence.md#widgets).

### Free-Path Test

1. A minimal host app plus a widget that shows its build number and the
   time its timeline was generated, so a stale extension cannot pass as new.
2. Two builds, ad-hoc and self-signed, each signed inside out (extension
   first). Test them separately; remove the first build and its widget
   before installing the second.
3. Package each as a DMG, download it through a browser so it gets the
   quarantine attribute, and install to `/Applications`.
4. Open the app once (Open Anyway), open the widget gallery, and check that
   the widget is listed; ask the user to add it to the desktop, since
   automation cannot drag widgets reliably.
5. Install a newer build in place and check that the widget shows the new
   build number.
6. Record macOS version, signing, each step's result, and
   `log show --last 10m --predicate 'process == "chronod"'` output.
   Ideally repeat on a Mac or user account that never had the app.

## Requirements

**Apple and Xcode**

- Widget extensions are sandboxed; Xcode's Widget Extension template sets
  `ENABLE_APP_SANDBOX = YES`.
- App Group containers are shared between processes whose signatures carry
  the same Team ID (Apple, "Configuring app groups"), which in practice
  means a paid account.
- Interactive widgets use `Button` and `Toggle` with App Intents (macOS 14
  and later). The intent type belongs to both the app and the extension
  targets. `perform()` runs in the extension process by default, so the
  state it changes must live where both processes can reach it; the system
  reloads the timeline after `perform()` returns.

### Data the Widget Can Read

| Path | Direction | Status |
|---|---|---|
| App Group container | Read and write | Needs a Team ID |
| Host writes a snapshot file; widget reads it through `com.apple.security.temporary-exception.files.home-relative-path.read-only` | Host → widget only | Used by one mature app (Claude-Usage-Tracker) |
| Non-sandboxed host writes into the widget's own container | Host → widget | Works in at least one ad-hoc app; since macOS 14, access to another app's container can prompt the user or be denied |
| Widget fetches or computes its own data | Widget only | No sharing needed |

Without an App Group, treat the widget as a one-way display: the host owns
the data and writes snapshots. An interactive button that must change real
data needs a write path back to the owner (open the app with a URL, or an
App Intent handled by the app); do not promise interactivity until that
path is verified.

## Keeping It Fresh

- Budget (Apple): a frequently viewed widget gets roughly 40 to 70
  refreshes a day; space timeline entries at least about five minutes
  apart. Reloads while the host app is in the foreground, App Intent
  actions, and appearance or locale changes do not count.
- The host reloads only when data changed: confirm a widget of that kind is
  placed with `WidgetCenter.shared.getCurrentConfigurations` (or
  `currentConfigurations()` on macOS 15 and later), then call
  `reloadTimelines(ofKind:)`. Throttling further (this skill suggests at
  most one reload a minute for frequently changing data) protects the
  budget; it is a choice, not an Apple rule.
- Write a heartbeat timestamp with the data so the widget can show "last
  updated" or a stale state when the host stopped running.
- Never drive a timeline every second; it pins Notification Center's CPU.
- Return quickly from `placeholder` and `getSnapshot`. Use sample data when
  `context.isPreview` is true (the gallery); otherwise show real data.

## Updates

- Keep the extension's version and build numbers identical to the host's;
  a mismatch makes widgets disappear.
- After an in-place update, an old extension process can keep running; the
  system rejects its output ("Bundle version did not match") and the widget
  stays blank until that process exits. Plan for it: on first launch after
  an update, check for a stale extension process belonging to this app and
  let the system restart it, then request a reload. Some apps re-register
  the extension with `pluginkit -a <path to .appex>` at launch.
- Include widget placement and in-place update in release checks; a widget
  that works on a clean install can still break on update.

## Adding a Widget to an Existing App

Follow [Existing app](existing-app.md#add-a-surface): create the target in
Xcode, move shared code to a package or `Shared/`, decide the data path from
the table above, and sign inside out: the `.appex` first with its own
entitlements, then the app, never with `codesign --deep`.
