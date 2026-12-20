# New App

Order matters: decide what the app is for and how it is used before
creating a project, and get one real flow running before widening.

## 1. Shape the Product

Capture the brief in the owner's language, up to a page. Reuse an
existing plan when available. Keep discussion in chat until project
writing is authorized.

- **Job**: the one thing the app does for its user, in a sentence.
- **Main moments**: the two or three situations where the user reaches for
  it (glance at a number, capture a thought, act on a selection).
- **Primary action and information**: what must be visible or one click
  away, what can wait in a detail view or settings.
- **Rhythm**: how often data changes and how fresh it must look (seconds,
  minutes, on demand); this decides refresh, timers, and idle cost.
- **States**: first run, empty, loading, error, permission denied, offline,
  lots of data.
- **Data**: what is stored, whether it is the user's own work (precious) or
  regenerable (caches, indexes), and how long it lives.

For visual character and references, use `design-taste` when available.
Tie each surface to a user action that can be demonstrated with fixtures.

## 2. Choose Surfaces

| The user mainly… | Surface |
|---|---|
| Glances at status or triggers quick actions while working in other apps | Menu bar item with a panel; no Dock icon |
| Works in the app for minutes at a time | Main window (sidebar plus content when there are several sections) |
| Edits files they own | Document-based app |
| Wants information visible without opening anything | Desktop widget, backed by the app |
| Triggers it from anywhere | Global hotkey opening a panel |
| Needs work to continue while windows are closed | A background helper or the app staying alive in the menu bar |

Combinations are normal: a menu bar item for the glance, a window for
management, settings for preferences, a widget for the desktop. Name each
surface's role so they do not duplicate one another. Read
[Windows and menu bar](windows-and-menu-bar.md) for the implementation of
each.

## 3. Check Capabilities and Sandbox

Before writing code, list every system capability the brief implies and
check each against the distribution path in
[Apple capabilities](apple-capabilities.md) and
[System integrations](system-integrations.md): account requirement,
permission prompt and usage string, entitlement, sandbox compatibility.
Then decide App Sandbox per target:

| App needs | Main app target |
|---|---|
| Accessibility control of other apps, arbitrary file access, Apple Events to many apps, unrestricted helpers | Not sandboxed |
| Only its own data, user-chosen files, network | Sandbox possible; Xcode's template enables it |
| Mac App Store later | Sandboxed from the start; changing later moves the data container |

Extensions (widgets, Quick Look, Finder Sync, Share) are always sandboxed.
Changing a shipped app's sandbox setting moves where its data lives; treat
it as a compatibility-affecting change ([Data](data.md#moving-data)).

## Preview consequential choices

If the decision depends on a small icon, a change of window size, an
inspector opening or a transition, use the smallest
[native preview](verification.md#native-previews) that answers it. Compare
a compact state with its expanded counterpart. Agree on what must stay
recognizable or stationary and carry it into the first working flow.
A routine change can go straight to the isolated development build.

## 4. Create the Project

Follow [Project setup](project-setup.md): synchronized-folder Xcode project
(or a Swift package for a tiny utility), build settings, development
identity, tokens file, layout, and CI. Add the app's AGENTS.md with build
and test commands from day one.

## 5. Ship One Working Flow

Build the single most important flow end to end before anything else: real
data model, real storage, the main surface, and its states. Then:

- Add snapshot mode early ([Verification](verification.md#snapshot-mode)),
  so every later screen is checked by rendering, not by guessing.
- Run it under the development identity; record the commands in AGENTS.md.

Only then add the other surfaces and features, each as its own slice.

## 6. Prepare to Ship

Before the first public build: the stable signing identity, Sparkle keys
and feed, the release workflow, and the README install section
([Distribution](distribution.md)). Setting these up after users exist means
a forced manual reinstall.

## 7. Leave the Records

By the first release keep the brief, an [architecture map](existing-app.md#the-architecture-map),
the agreed design decisions and AGENTS.md current. They may share a
document. Link the approved reference and its verification steps once.
