# native-mac-kit

English | [简体中文](README.zh.md)

An agent skill for building native macOS apps in Swift with Claude Code, Codex, and other coding agents. It guides the agent through the whole life of an app: designing a new one, taking over an existing project, adding features, changing requirements after release, and signing and shipping updates. That includes a release path that needs **no paid Apple Developer account**.

It's meant for people who don't know Swift well and build Mac apps mainly through an agent.

## Install

```bash
npx skills add JS-banana/native-mac-kit -g   # drop -g to install for the current project only
```

Claude Code loads the skill when a task calls for it, and you can also run `/native-mac-app`. In Codex, mention `$native-mac-app` to use it, because Codex shows the model skill names only, not their descriptions. The skill follows the [Agent Skills](https://agentskills.io) format, so other compatible agents can use it too.

## What it helps with

- **Start a new app** ("Build a menu bar app that shows CPU usage"): pins down the purpose, main actions, and states first, picks the form (menu bar, window, or widget), and checks capabilities and sandboxing. Then it sets up the project and gets one core flow working.
- **Take over an app** ("Help me make sense of this Mac project"): gets it building, finds everywhere it writes data, and keeps the dev build away from real data. Then it writes a project map you can read, `docs/ARCHITECTURE.md`.
- **Add a feature** ("Add a menu bar item", "Add a desktop widget"): builds small changes directly and plans larger ones first, listing the entry points, data, and invariants they touch.
- **Change requirements** ("Change the data model for history"): traces every affected screen, stored data, and setting, writes the migration, and tests upgrading from the last public release.
- **Use Apple frameworks** ("Sync with Reminders", "Add a Shortcuts action"): checks accounts, sandboxing, permission prompts, and what happens when access is denied, before writing code.
- **Sign and ship** ("I don't have a paid account. Set up auto-updates and GitHub releases"): sets up a self-signed certificate so permissions survive updates, Sparkle auto-updates, GitHub Actions builds, and release checks.

Verification scales with the risk of each change and relies on running the app, not reading code: builds, logic tests, offscreen screenshots in light and dark mode, and hands-on checks in an isolated dev build. The skill tells you what it couldn't verify.

## Companion skills

This skill covers native behavior and engineering. It leaves the rest to skills that already do it well:

- **SwiftUI idioms and performance**: Apple's `swiftui-specialist`, which ships with Xcode 27. Export it with `xcrun agent skills export --output-dir <skills-dir> --replace-existing`.
- **Swift concurrency**: [Swift Concurrency Agent Skill](https://github.com/AvdLee/Swift-Concurrency-Agent-Skill) by Antoine van der Lee.
- **Visual design**: [design-taste](https://github.com/JS-banana/jkk-skills/tree/main/skills/design-taste).

## Where the rules come from

The rules draw on Apple's documentation and Xcode templates, practices shared by mature open-source Mac apps (Stats, Maccy, CodeEdit, NetNewsWire, tinycast, macshot, and others), and tests on a real Mac. The [evidence log](references/evidence.md) records each rule's source, how many mature projects follow it, and when it was last checked. Findings that change between macOS releases, such as signing, Gatekeeper, and widgets, are flagged there for re-checking.

## Status

The kit is documentation only for now. Starter templates and release scripts will be extracted from a real project when the next app starts. Whether desktop widgets work without a paid account is still open: community reports conflict, and a controlled test is pending. See [Widgets](references/widgets.md).

## License

[MIT](LICENSE)
