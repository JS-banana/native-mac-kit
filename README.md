# native-mac-kit

English | [简体中文](README.zh.md)

An agent skill for building native macOS apps with Claude Code, Codex, and other AI coding agents. It covers the whole life of an app: designing and setting up a new one, taking over an existing project, adding features, changing requirements after release, and signing, auto-updating, and shipping it. That includes a release path that works **without a paid Apple Developer account**.

It's built for people who don't know Swift well and build Mac apps mostly through an agent.

## Install

```bash
npx skills add JS-banana/native-mac-kit -g
```

Leave out `-g` to install it for the current project only. The skill follows the [Agent Skills specification](https://agentskills.io). Claude Code loads it automatically when a task matches, and you can also run it with `/native-mac-app`. Codex shows the model only skill names, not descriptions, so mention `$native-mac-app` to call it.

## What it helps with

| You're… | For example | The skill… |
|---|---|---|
| Starting a new app | "Build a menu bar app that shows CPU usage" | Pins down the purpose, main actions, and every state first. Then it picks the form (menu bar, window, widget), checks the system capabilities and sandboxing involved, sets up the project, and gets one core flow working end to end |
| Taking over an app | "I'm taking over this Mac project. Help me make sense of it" | Gets the build running, finds every place the app writes data, makes sure the dev build can't touch real data, then writes a project map you can actually read: `docs/ARCHITECTURE.md` |
| Adding a feature or entry point | "Add a menu bar item", "Add a desktop widget" | Sizes the change first. Small changes go straight in; larger ones start with a short plan listing the entry points, data, and invariants they affect |
| Changing requirements later | "Change the data model for history" | Lists every screen, piece of stored data, and setting affected, writes the migration, and tests upgrading from the last public release |
| Using Apple frameworks | "Sync with Reminders", "Add a Shortcuts action" | Checks accounts, sandboxing, permission prompts, and what happens when access is denied before writing any code |
| Signing, updating, and shipping | "I don't have a paid account. Set up auto-updates and GitHub releases" | Sets up a self-signed certificate (so permissions survive updates), Sparkle auto-updates, GitHub Actions builds, and release checks |

Verification scales with the risk of each change and relies on running things, not reading code: builds, logic tests, offscreen screenshots in light and dark mode, and hands-on use of an isolated dev build. Anything left unverified is reported as such.

## Where the rules come from

The rules draw on Apple's documentation and Xcode templates, practices shared by mature open-source Mac apps (Stats, Maccy, CodeEdit, NetNewsWire, tinycast, macshot, and others), and tests run on a real Mac. The [evidence log](references/evidence.md) records each rule's source, how many mature projects follow it, and when it was last checked. Findings that change between macOS releases, such as signing, Gatekeeper, and widgets, are flagged there for re-checking.

SwiftUI style and performance are left to `swiftui-specialist`, which Apple ships with Xcode 27, and visual design to [design-taste](https://github.com/JS-banana/jkk-skills/tree/main/skills/design-taste). This skill doesn't duplicate them. To export Apple's skills:

```bash
xcrun agent skills export --output-dir <skills-dir> --replace-existing
```

## Status

The kit is documentation only for now. Starter templates and release scripts will be extracted from a real project when the next new app starts. Whether desktop widgets work when distributed without a paid account is still open: community reports conflict, and a controlled test is pending. See [Widgets](references/widgets.md) for details.

## License

[MIT](LICENSE)
