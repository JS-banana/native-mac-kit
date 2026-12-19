# Data

## Choose the Store

| Data | Store | Notes |
|---|---|---|
| Settings and small flags | `UserDefaults` / `@AppStorage`; Defaults when model code reads them | Most mature apps do this; a sandboxed extension reads them only through an App Group suite, which needs a Team ID |
| A modest amount of the user's own records (hundreds to a few thousand, loaded whole) | Codable JSON files | Atomic writes, tolerant decoding |
| Many records, queries, search, history | SQLite through GRDB (or the system SQLite API) | Versioned migrations with `DatabaseMigrator` |
| A model graph that fits SwiftData, macOS 14+ | SwiftData | Define `VersionedSchema` and a `SchemaMigrationPlan` from the first release; few mature Mac apps use it yet |
| Secrets | Keychain | Never in defaults or files |
| Regenerable caches and indexes | Files or SQLite under Caches or Application Support | May be deleted and rebuilt |

Core Data and Realm are absent from the mature apps sampled; do not
introduce them into a new app.

## Where It Lives

- User data: `FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)`
  plus the bundle identifier. A sandboxed app gets its own container
  automatically.
- Derive the store root from the build configuration, so the development
  identity writes to its own folder and automated runs (tests, snapshot
  mode) use a temporary directory. Code that opens a store refuses to start
  in automated mode unless the root was overridden.

## Ownership and Writes

- Each store has one owner that writes it: a model or service in the main
  app. Widgets, helpers, and extensions read snapshots the owner writes;
  when another process must change data, it asks the owner (URL scheme,
  XPC, App Intent handled by the app) or writes a request the owner applies.
- An existing app may have several writers by design, such as an extension
  writing under a lock and the app merging the changes. Record each writer
  and how the writes are coordinated in the architecture map; do not
  collapse them as a side effect of another change.
- Write files atomically (`data.write(to: url, options: .atomic)`); use WAL
  mode for SQLite. Commit before telling the user an action succeeded.
- Never copy a live SQLite file: committed transactions may still sit in
  the `-wal` file. Back up or move a database with SQLite's backup API
  (GRDB's `backup(to:)`) or `VACUUM INTO`, or close every connection first,
  then check the copy's records, not just that it opens.

## Versions and Migrations

- **Settings**: an integer `settingsVersion` key; on launch, run each
  migration step from the stored version to the current one, idempotently,
  then save the new version.
- **JSON files**: a `formatVersion` field; decode old versions explicitly.
  A missing optional field falls back to a default. For regenerable data, a
  bad element may be skipped and logged. For the user's own records, an
  element that fails to decode is kept as raw JSON and written back
  unchanged, or the store opens read-only until it is repaired; a full save
  must never drop records the app could not read. Test it: corrupt one
  record, edit another, save, reopen, and check that both are still there.
- **SQLite (GRDB)**: register migrations in order with
  `DatabaseMigrator`; never edit or delete a migration that has shipped.
- **SwiftData**: version schemas from the first public release; a store
  that later needs a custom migration and has no versioned schema is hard to
  rescue.
- **Tests**: keep a fixture of each shipped format and test migrating each
  one to the current version. A compatibility-affecting change also runs an
  upgrade from the build users actually have (the last public release, or
  for a never-published app the last build in use, or a historical commit)
  with real-shaped data.

## An Existing Core Data or SwiftData Store

New apps do not adopt Core Data, but an app being taken over may already
use it. Read before changing anything:

- **Model versions**: the current version (`.xccurrentversion` inside the
  `.xcdatamodeld`) and every shipped one. A shipped version is never
  edited; a change adds a new version. For SwiftData, the `VersionedSchema`
  list and the `SchemaMigrationPlan`.
- **How the store opens**: `shouldMigrateStoreAutomatically` and
  `shouldInferMappingModelAutomatically` decide whether opening it
  migrates it; note which processes open it and which of them may migrate.
- **Other processes**: persistent history (`NSPersistentHistoryTrackingKey`)
  and remote change notifications
  (`NSPersistentStoreRemoteChangeNotificationPostOptionKey`) are how one
  process learns of another's writes.

Before a migration, back up the store with
`NSPersistentStoreCoordinator.replacePersistentStore(at:destinationOptions:withPersistentStoreFrom:sourceOptions:type:)`,
which copies an SQLite store while honoring its locks and journal files,
and keep the backup until the migrated store opens. A build with an older
model cannot open the migrated store (`NSPersistentStoreIncompatibleVersionHashError`),
so the backup is also the way back after a downgrade.

## When Opening Fails

| Data | On failure |
|---|---|
| Precious (the user's own work) | Keep the original file untouched, report the error in the UI, log it, offer export or a backup location; never delete, recreate, or silently open an empty store |
| Regenerable | Delete and rebuild (with SQLite, remove the `-wal` and `-shm` files too), then log it |

Back up a precious store before running a migration, and keep the backup
until the migrated store has opened successfully.

## Moving Data

Changing the bundle identifier, turning the sandbox on, or moving the store
changes where data lives. Ship a one-time migration that copies (not
moves) the old data, verifies it opened, and leaves the old copy until a
later release. Test it from a real older install.

## Sync Without iCloud

Without a paid account there is no CloudKit. Options: a folder the user
picks (iCloud Drive, Dropbox) holding exported snapshots or record files,
written atomically and reread on change, never a live SQLite database; or a
server the user controls. A sandboxed app needs the read-write
user-selected files entitlement (the template grants read-only), keeps
access with a security-scoped bookmark
(`bookmarkData(options: .withSecurityScope, ...)`), recreates it when it
goes stale, and pairs every `startAccessingSecurityScopedResource()` with
`stopAccessingSecurityScopedResource()`. Two Macs writing the same file
need a conflict rule before the feature ships.

## Logging

- `os.Logger(subsystem: <bundle id>, category: <module>)`, one category per
  area (storage, sync, updates, permissions).
- Mark values `privacy: .private` unless they are safe to read in a bug
  report; never log user content or secrets.
- Log every failed open, migration, and write with enough context to
  diagnose it; show the user a short message, not the log.
- Read logs with `log stream --predicate 'subsystem == "<bundle id>"'`.
