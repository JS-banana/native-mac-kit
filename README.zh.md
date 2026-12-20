# native-mac-kit

[English](README.md) | 简体中文

一份给 Claude Code、Codex 等 AI Agent 用的原生 macOS 应用开发技能，覆盖一个应用的完整生命周期：设计新应用、接手已有项目、加功能、上线后改需求，以及签名和发布更新。规则依据 Apple 官方文档和成熟开源 Mac 应用的共同做法，每条的出处和核实日期都记在[证据台账](references/evidence.md)里（英文）。

适合不熟悉 Swift、主要靠 Agent 开发 Mac 应用的人。

## 安装

```bash
npx skills add JS-banana/native-mac-kit -g   # 去掉 -g 则只装到当前项目
```

Claude Code 会在任务需要时自动启用，也可以输入 `/native-mac-app` 手动调用。Codex 给模型看的技能列表只有名字、没有描述，建议用 `$native-mac-app` 点名调用。技能遵循 [Agent Skills](https://agentskills.io) 格式，其他兼容的 Agent 也能用。

## 能帮你做什么

- **做新应用**（如「做一个显示 CPU 占用的菜单栏小工具」）：先理清用途、主要操作和各种状态，再选形态（菜单栏、窗口或小组件）、核对系统能力和沙盒，然后搭工程，先跑通一条核心流程。
- **先看设计效果**（如「这几个图标放在 Mac 上怎么样」）。先在浅深背景上[对比小尺寸图标](references/verification.md#menu-bar-and-dock)，再看菜单栏和 Dock 的实际显示。动效检查包括过渡中途的画面和开启“减少动态效果”后的同一操作。
- **接手已有应用**（如「接手这个 Mac 项目，先帮我理清楚」）：运行任何东西之前，先查清所有写入数据的位置，确保开发版和测试碰不到真实数据；再给你一份读得懂的项目地图和风险清单，你同意后才写进项目文档。
- **加功能**（如「加个菜单栏入口」「加桌面小组件」）：简单的直接做；复杂的先写短方案，列出涉及的入口、数据和不变量。
- **后期改需求**（如「改一下历史记录的数据结构」）：列出受影响的所有界面、旧数据和设置，写迁移，并测试从上一个公开版本升级。
- **用 Apple 生态能力**（如「同步到提醒事项」「加快捷指令」）：动手前先查清账号、沙盒、权限说明，以及用户拒绝授权时怎么处理。
- **签名和发布**（如「帮我配好自动更新和 GitHub 发布」）：有 Apple 付费开发者账号就用 Developer ID 签名并公证；没有就用自签名证书，更新后不丢权限，但用户第一次打开时要手动允许一次，这类版本里的桌面小组件能否正常使用也还没验证。两种情况都会配好 Sparkle 自动更新、GitHub Actions 出包和发布验收。

验证按改动的风险分级。Agent 会区分设计预演、真实组件渲染、隔离开发版中的操作和 macOS 实机表现，写清验证了什么、还缺哪些证据。

## 配合使用的技能

这个技能负责原生行为和工程，其余部分交给已经做得很好的技能：

- **SwiftUI 写法和性能**：Apple 随 Xcode 27 提供的 `swiftui-specialist`，用 `xcrun agent skills export --output-dir <技能目录> --replace-existing` 导出。
- **Swift 并发**：Antoine van der Lee 的 [Swift Concurrency Agent Skill](https://github.com/AvdLee/Swift-Concurrency-Agent-Skill)。
- **视觉设计**：[design-taste](https://github.com/JS-banana/jkk-skills/tree/main/skills/design-taste)。

## License

[MIT](LICENSE)
