# native-mac-kit

English | [简体中文](README.zh.md)

An agent skill for building native macOS apps in Swift with Claude Code, Codex, and other coding agents. It guides the agent through the whole life of an app: designing a new one, taking over an existing project, adding features, changing requirements after release, and signing and shipping updates. Its rules follow Apple's documentation and practices shared by mature open-source Mac apps, and the [evidence log](references/evidence.md) records where each rule comes from and when it was last checked.

It's meant for people who don't know Swift well and build Mac apps mainly through an agent.

## Install

```bash
npx skills add JS-banana/native-mac-kit -g   # drop -g to install for the current project only
```

Claude Code loads the skill when a task calls for it, and you can also run `/native-mac-app`. In Codex, mention `$native-mac-app` to use it, because Codex shows the model skill names only, not their descriptions. The skill follows the [Agent Skills](https://agentskills.io) format, so other compatible agents can use it too.

## What it helps with

- **Start a new app** ("Build a menu bar app that shows CPU usage"): pins down the purpose, main actions, and states first, picks the form (menu bar, window, or widget), and checks capabilities and sandboxing. Then it sets up the project and gets one core flow working.
- **Preview a design** ("Show me how these icons look on my Mac"). [Compare icons](references/verification.md#menu-bar-and-dock) at small sizes against light and dark backgrounds, then check actual menu bar and Dock placement. For motion, review a transition frame by frame and try the same action with Reduce Motion.
- **Take over an app** ("Help me make sense of this Mac project"): before running anything, finds everywhere it writes data and makes sure dev builds and tests can't touch real data. Then it gives you a project map you can read and a list of the risks it found, and saves the map into the project's docs only once you agree.
- **Add a feature** ("Add a menu bar item", "Add a desktop widget"): builds small changes directly and plans larger ones first, listing the entry points, data, and invariants they touch.
- **Change requirements** ("Change the data model for history"): traces every affected screen, stored data, and setting, writes the migration, and tests upgrading from the last public release.
- **Use Apple frameworks** ("Sync with Reminders", "Add a Shortcuts action"): checks accounts, sandboxing, permission prompts, and what happens when access is denied, before writing code.
- **Sign and ship** ("Set up auto-updates and GitHub releases"): uses Developer ID and notarization if you have a paid Apple Developer account. Without one, it signs with a self-signed certificate so permissions survive updates; users approve the app once on first launch, and widgets in these builds are still unverified. Either way, it sets up Sparkle auto-updates, GitHub Actions builds, and release checks.

Verification scales with the risk of each change. The agent distinguishes a design proposal from a render of real components, interactions in an isolated development build, and behavior observed on macOS. It reports what it tested and what remains unverified.

## Companion skills

This skill covers native behavior and engineering. It leaves the rest to skills that already do it well:

- **SwiftUI idioms and performance**: Apple's `swiftui-specialist`, which ships with Xcode 27. Export it with `xcrun agent skills export --output-dir <skills-dir> --replace-existing`.
- **Swift concurrency**: [Swift Concurrency Agent Skill](https://github.com/AvdLee/Swift-Concurrency-Agent-Skill) by Antoine van der Lee.
- **Visual design**: [design-taste](https://github.com/JS-banana/jkk-skills/tree/main/skills/design-taste).

## License

[MIT](LICENSE)
