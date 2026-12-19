# Widgets

## Status Without a Paid Account (checked 2026-12-19)

- Every mature open-source app found with a macOS widget (Stats,
  whatcable, OnlySwitch, Claude-Usage-Tracker) signs with Developer ID.
- Several small projects report the system's `chronod` purging widget
  extensions that are ad-hoc or self-signed ("purging instead because we
  shouldn't cache it"), including one test on macOS 27.2.1. One README says
  macOS 26 rejects widgets without an Apple-issued certificate.
- Against that, an ad-hoc-signed app distributed as a DMG has been observed
  showing its widgets on macOS 27.2, and one small project claims the same.
  The conditions that separate the two outcomes are unknown.

So: Developer ID is the known path. The free path is unverified. Before
promising a widget without a paid account, run the test below on the macOS
version that matters, then record the result in
[Evidence](evidence.md#widgets).

### Free-Path Test

1. A minimal host app plus a widget extension that shows a fixed string.
2. Two builds: ad-hoc signed and signed with the self-signed identity, each
   signed inside out (extension first).
3. Package each as a DMG, download it through a browser so it gets the
   quarantine attribute, and install to `/Applications`.
4. Open the app once (Open Anyway), open the widget gallery, and check that
   the widget is listed; ask the user to add it to the desktop, since
   automation cannot drag widgets reliably.
5. Replace the app with a newer build in place and check that the widget
   still renders.
6. Record macOS version, signing, each step's result, and
   `log show --last 10m --predicate 'process == "chronod"'` output.

## Requirements (Apple)

- The widget extension is sandboxed.
- Its data must be readable from inside that sandbox:
  - an App Group container (needs a Team ID, so a paid account in practice);
  - a file the host app writes where the widget may read it, through a
    read-only home-relative temporary exception
    (`com.apple.security.temporary-exception.files.home-relative-path.read-only`)
    in the widget's entitlements;
  - the widget's own container, written by a host app that is not
    sandboxed;
  - or data the widget fetches or computes itself.
- Interactive widgets use `Button` and `Toggle` with App Intents (macOS 14
  and later). `perform()` runs in the extension process by default, so the
  state it changes must live where both processes can reach it; the system
  reloads the timeline after `perform()` returns.

## Keeping It Fresh

- Budget: a frequently viewed widget gets roughly 40 to 70 refreshes a day;
  space timeline entries at least about five minutes apart. Reloads while
  the host app is in the foreground, App Intent actions, and appearance or
  locale changes do not count against the budget.
- The host reloads only when data changed: confirm a widget of that kind is
  placed with `WidgetCenter.shared.getCurrentConfigurations` (or
  `currentConfigurations()` on macOS 15 and later), then call
  `reloadTimelines(ofKind:)`. Throttle to at most one reload per minute.
- Write a heartbeat timestamp with the data so the widget can show "last
  updated" or a stale state when the host stopped running.
- Never drive a timeline every second; it pins Notification Center's CPU.
- `placeholder` and `getSnapshot` return quickly with sample data, or the
  gallery preview stays blank.

## Updates

- Keep the extension's version and build numbers identical to the host's;
  a mismatch makes widgets disappear.
- After an in-place update, an old extension process can keep running; the
  system rejects its output ("Bundle version did not match") and the widget
  stays blank until that process exits. Plan for it: on first launch after
  an update, check for a stale extension process belonging to this app and
  let the system restart it, then request a reload. Some apps re-register
  the extension with `pluginkit -a <path to .appex>` at launch.
- Include widget placement and in-place update in the release checks; a
  widget that works on a clean install can still break on update.

## Signing

Sign inside out: the `.appex` first with its own entitlements, then the
app. Never `codesign --deep`, which applies one entitlement set to every
nested bundle.
