# Data

## Choose the Store

| Data | Store | Notes |
|---|---|---|
| Settings and small flags | `UserDefaults` / `@AppStorage`; Defaults when model code or several processes share them | Most mature apps do this |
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
- Write files atomically (`data.write(to: url, options: .atomic)`); use WAL
  mode for SQLite. Commit before telling the user an action succeeded.

## Versions and Migrations

- **Settings**: an integer `settingsVersion` key; on launch, run each
  migration step from the stored version to the current one, idempotently,
  then save the new version.
- **JSON files**: a `formatVersion` field; decode old versions explicitly.
  Decode tolerantly: a missing field falls back to a default, a bad element
  is skipped and logged, never the whole file.
- **SQLite (GRDB)**: register migrations in order with
  `DatabaseMigrator`; never edit or delete a migration that has shipped.
- **SwiftData**: version schemas from the first public release; a store
  that later needs a custom migration and has no versioned schema is hard to
  rescue.
- **Tests**: keep a fixture of each shipped format and test migrating each
  one to the current version. A compatibility-affecting change also runs an
  upgrade from the last public build with real-shaped data.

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
picks (iCloud Drive, Dropbox) holding the app's files, written atomically
and reread on change; or a server the user controls. A sandboxed app keeps
access to a user-chosen folder with a security-scoped bookmark
(`bookmarkData(options: .withSecurityScope, ...)`,
`startAccessingSecurityScopedResource()`). Two Macs writing the same file
need a conflict rule before the feature ships.

## Logging

- `os.Logger(subsystem: <bundle id>, category: <module>)`, one category per
  area (storage, sync, updates, permissions).
- Mark values `privacy: .private` unless they are safe to read in a bug
  report; never log user content or secrets.
- Log every failed open, migration, and write with enough context to
  diagnose it; show the user a short message, not the log.
- Read logs with `log stream --predicate 'subsystem == "<bundle id>"'`.
