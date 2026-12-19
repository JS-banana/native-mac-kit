# native-mac-kit

一份给 AI Agent 用的原生 macOS 应用开发技能：从新应用的设计、工程搭建，到接手已有项目、加功能、改需求，再到签名、自动更新和发布，每个阶段都按 Apple 官方文档和成熟开源 Mac 应用的通行做法来做，包括**没有 Apple 付费开发者账号**时也能走通的发布路线。

适合不熟悉 Swift、主要靠 Claude Code、Codex 等 Agent 开发 Mac 应用的人。

## 安装

```bash
npx skills add JS-banana/native-mac-kit --skill native-mac-app -g
```

去掉 `-g` 则只装到当前项目。技能遵循 [Agent Skills 规范](https://agentskills.io)。Claude Code 会按描述自动启用，也可以输入 `/native-mac-app` 手动调用；Codex 给模型看的技能列表只有名字，建议用 `$native-mac-app` 点名调用。

## 能帮你做什么

| 你在做的事 | 例如 | 技能会 |
|---|---|---|
| 做一个新应用 | 「做一个显示 CPU 占用的菜单栏小工具」 | 先理清用途、主要操作和各种状态，再选形态（菜单栏、窗口、小组件）、核对系统能力和沙盒，然后搭工程，先跑通一条核心流程 |
| 接手已有应用 | 「接手这个 Mac 项目，先帮我理清楚」 | 先跑通构建，查清所有写入数据的位置，确认开发版碰不到真实数据，再写一份你读得懂的项目地图 `docs/ARCHITECTURE.md` |
| 加功能、加入口 | 「给它加个菜单栏入口」「加桌面小组件」 | 先分简单和复杂：简单的直接做；复杂的先写短方案，列出影响的入口、数据和不变量 |
| 后期改需求 | 「改一下历史记录的数据结构」 | 列出受影响的所有界面、旧数据和设置，写迁移，并测试从上一个公开版本升级 |
| 用 Apple 生态能力 | 「同步到提醒事项」「加快捷指令」 | 先查账号、沙盒、权限说明和授权被拒时的处理，再动手 |
| 签名、更新、发布 | 「没有付费账号，帮我配好自动更新和 GitHub 发布」 | 自签名证书（更新后不丢权限）、Sparkle 自动更新、GitHub Actions 出包和发布验收 |

验证按改动的风险分级，靠真正运行而不是读代码：构建、逻辑测试、浅色和深色的离屏截图、在隔离的开发版里实际操作，没验证到的如实写出来。

## 依据从哪来

规则来自 Apple 文档和 Xcode 模板、多个成熟开源 Mac 应用（Stats、Maccy、CodeEdit、NetNewsWire、tinycast、macshot 等）的共同做法，以及在本机实测的结果。每条规则的出处、采用项目数和核实日期都记在 [证据台账](skills/native-mac-app/references/evidence.md)。签名、Gatekeeper、小组件这类会随系统版本变化的结论，台账里标了需要复核。

SwiftUI 的写法和性能交给 Apple 随 Xcode 27 提供的 `swiftui-specialist`，视觉审美交给 [design-taste](https://github.com/JS-banana/jkk-skills/tree/main/skills/design-taste)，这里不重复。导出 Apple 的技能：

```bash
xcrun agent skills export --output-dir <技能目录> --replace-existing
```

## 现状

目前只有技能文档，还没有起步模板和发布脚本，打算等下一个新应用开工时从真实项目里抽出来。没有付费账号时桌面小组件能否正常分发，社区证据互相矛盾，还在等实测，详见[小组件](skills/native-mac-app/references/widgets.md)。

## License

[MIT](LICENSE)
