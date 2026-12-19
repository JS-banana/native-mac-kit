# Apple Capabilities

## Check Order

For every system capability a feature needs, settle these before design,
and record them in the plan:

1. **Account**: does it need the paid program? (table below)
2. **Sandbox and entitlement**: what the target needs; whether the
   capability works in the sandbox at all.
3. **Usage string**: the Info.plist key; without it the request fails or
   the app is terminated.
4. **Request and states**: when to ask (in context, after explaining), and
   what the app does when denied, restricted, or revoked later.
5. **Signing**: grants follow the code signature, so they survive updates
   only with a stable identity ([Distribution](distribution.md)).
6. **Verification**: test the denied and revoked paths, not only the
   granted one.

## Without a Paid Account (dated 2026-12-19)

| Capability | Status | Requirements |
|---|---|---|
| iCloud (CloudKit, documents, key-value), push, Sign in with Apple, time-sensitive notifications, Associated Domains | Not available | Paid program |
| Calendar and Reminders (EventKit) | Works | Usage strings; sandboxed or hardened-runtime targets add the calendars entitlement |
| Local notifications | Mixed reports | Real app bundle whose signing identifier equals the bundle identifier; test on the release build |
| Contacts, Location, Photos | Should work; few examples | Usage strings; the matching `personal-information` entitlement when the target is sandboxed or uses the hardened runtime |
| App Intents, Shortcuts, Spotlight | Works when built with Xcode | Xcode generates `Metadata.appintents`; a bare `swift build` does not |
| URL scheme, Services menu, AppleScript | Works | Info.plist declarations |
| Quick Look and Finder Sync extensions | Reported to load when ad-hoc signed | Extension sandboxed; the user may need to enable it |
| Share extension | Unverified | — |
| Safari web extension | Not distributable | Safari ignores unsigned extensions; the developer setting resets on quit |
| Desktop widgets | Unresolved | [Widgets](widgets.md) |

Every mature open-source Mac app sampled ships with Developer ID or the
App Store, so "works" here rests on Apple documentation and smaller
projects. Verify on a real downloaded build before promising a feature.

## Calendar and Reminders (EventKit)

macOS 14 split access levels:

| Need | Request | Info.plist key |
|---|---|---|
| Read and write events | `requestFullAccessToEvents()` | `NSCalendarsFullAccessUsageDescription` |
| Only add events | `requestWriteOnlyAccessToEvents()` | `NSCalendarsWriteOnlyAccessUsageDescription` |
| Reminders | `requestFullAccessToReminders()` (no write-only level) | `NSRemindersFullAccessUsageDescription` |

- Check `EKEventStore.authorizationStatus(for:)` for `.fullAccess`,
  `.writeOnly`, `.denied`, `.restricted`, `.notDetermined`; keep the older
  `requestAccess(to:)` path only when supporting macOS 13.
- A missing usage string makes the request return denied without a prompt.
- Sandboxed or hardened-runtime targets add
  `com.apple.security.personal-information.calendars`.
- **Write-only (adding events)**: the app cannot read events back, and a new
  item has no identifier until it is saved. Record a local pending
  operation before saving; if the outcome is unknown after a crash, mark it
  for the user instead of saving again, which would create a duplicate.
- **Full-access sync**: save, then store the item's identifier with your
  record; reconcile by refetching, since identifiers can change when the
  user's calendars sync. Syncing an unchanged state a second time should
  write nothing.
- Listen for `EKEventStoreChanged` and refetch; items can change on the
  user's phone at any time.

## Local Notifications

- `UNUserNotificationCenter.current().requestAuthorization(options:)` from
  a real `.app`; set the delegate early to handle actions.
- Reports conflict for ad-hoc builds (some get "not allowed"); a build whose
  signing identifier differs from its bundle identifier fails. Test the
  signed release build, and degrade gracefully (in-app indicator) when
  notifications are off.

## App Intents and Shortcuts

- App Shortcuts and intents the app performs live in the app target, with
  `AppShortcutsProvider`.
- An intent used by an interactive widget (`Button(intent:)`) must be a
  member of both the app and the widget extension targets; by default it
  runs in the extension process and changes data through the data owner
  ([Data](data.md#ownership-and-writes)).
- Build with Xcode (or `xcodebuild`), which extracts the intent metadata.

## Extensions Other Than Widgets

- All app extensions are sandboxed; the system refuses to load an
  unsandboxed Finder Sync or Quick Look extension.
- Create them as Xcode targets; sign inside out.
- Expect the user to enable some in System Settings → General → Login Items
  & Extensions; say so in onboarding.

## URL Schemes and Automation

- Treat every URL the app receives as untrusted input: validate parameters,
  ignore unknown actions, and never perform destructive or sensitive
  actions from a URL without confirmation.
- The development build registers its own scheme.
- Sending Apple Events to other apps needs `NSAppleEventsUsageDescription`
  (and `com.apple.security.automation.apple-events` under the hardened
  runtime); the user approves each target app once.
- Making the app scriptable: `NSAppleScriptEnabled` plus a scripting
  definition (`OSAScriptingDefinition`).
