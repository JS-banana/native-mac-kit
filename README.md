# native-mac-kit

让 AI Agent 稳定地做出原生 macOS 应用：工程结构、窗口与菜单栏、系统集成、界面自检、签名与自动更新，包括**不买 Apple 付费开发者账号**也能走通的发布路线。

每条规则都来自 Apple 官方文档，或多个成熟开源 Mac 应用的共同做法（Stats、Maccy、CodeEdit、NetNewsWire、tinycast、macshot 等）。依据、采用项目数和核实日期都记在 [证据台账](skills/native-mac-app/references/evidence.md) 里。

## 安装

```bash
# 安装到当前项目
npx skills add JS-banana/native-mac-kit --skill native-mac-app

# 全局可用
npx skills add JS-banana/native-mac-kit --skill native-mac-app -g
```

技能遵循 [Agent Skills 规范](https://agentskills.io)，Claude Code、Codex 等都能用。安装后直接描述任务即可触发，例如：

- 「做一个显示 CPU 占用的菜单栏小工具，点开是一个小面板」
- 「给这个应用加开机自启和全局快捷键」
- 「我没有付费开发者账号，帮我配好签名、自动更新和 GitHub 发布」

## 覆盖什么

| 主题 | 内容 |
|---|---|
| [工程](skills/native-mac-app/references/project-setup.md) | 同步文件夹工程、Swift 6 并发设置、目录分层、间距 token、CI 检查 |
| [窗口与菜单栏](skills/native-mac-app/references/windows-and-menu-bar.md) | `NSStatusItem` 加面板、无 Dock 图标、菜单栏应用里的设置窗口、材质 |
| [系统集成](skills/native-mac-app/references/system-integrations.md) | 开机自启、全局快捷键、偏好与钥匙串、权限引导、辅助进程 |
| [桌面小组件](skills/native-mac-app/references/widgets.md) | 数据共享、刷新预算、更新后空白的原因、免费分发的现状 |
| [分发](skills/native-mac-app/references/distribution.md) | 自签名证书、Sparkle 2、GitHub Actions 发版、个人 Homebrew tap |
| [验收](skills/native-mac-app/references/verification.md) | 快照模式、分层报告、测试时的数据安全 |

SwiftUI 的写法和性能交给 Apple 随 Xcode 提供的 `swiftui-specialist`，视觉审美交给 [design-taste](https://github.com/JS-banana/jkk-skills/tree/main/skills/design-taste)，这里不重复。导出 Apple 的技能：

```bash
xcrun agent skills export --output-dir <技能目录> --replace-existing
```

## 现状

v0.1：只有技能文档。下一步：

- 起步模板：同步文件夹工程、根状态、菜单栏两种写法、快照模式、CI
- 发布脚本：自签名签名、Sparkle 签名与 appcast、DMG、GitHub Release
- 小组件免费分发的受控实测（目前社区证据互相矛盾，见 [小组件](skills/native-mac-app/references/widgets.md)）

## License

[MIT](LICENSE)
