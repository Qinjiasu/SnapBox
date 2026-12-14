# SnapBox

把每天只打开一次的原生 App，换成一颗干净的网页图标。零后端、零账号、零追踪的 iOS 17+ SwiftUI 工具。

| | |
|---|---|
| Bundle ID | `com.qgg.snapbox` |
| 显示名称 | SnapBox |
| 最低系统 | iOS 17.0 |
| Swift | 6.0（Xcode 16 / macos-15 runner） |
| 工程生成 | XcodeGen（`project.yml`） |
| 内购 | `com.qgg.snapbox.pro.lifetime` · $0.99 一次买断（NonConsumable） |
| 免费额度 | 5 个自定义轻应用 |
| 支持邮箱 | gegesuiyuan@gmail.com |
| 常驻入口 | `https://x.com/Qgg1688` |

## 快速开始

```bash
brew install xcodegen
cd SnapBox
xcodegen generate
open SnapBox.xcodeproj
```

在 **Signing & Capabilities** 里选 Team，插上 iPhone 直接跑。模拟器可以看界面，但描述文件安装要真机。

## 功能

- **我的盒子**：28 张预置卡片（AI 工具 / Web3 看板 / 效率 / 社交 / 阅读 / 金融），按分类筛选、按名称或网址搜索；自定义名称、网址、分类、60 个 SF Symbol 图标与 10 组配色。
- **Safari 打开**：`SFSafariViewController` 内打开网站，登录状态与 Safari 共用；长按卡片可「在 Safari 中打开」走系统 Safari。
- **桌面图标**：`WebClipBuilder` 在本机拼出一份 `com.apple.webClip.managed` 描述文件（Label / URL / FullScreen / IsRemovable / Icon），并用 `UIGraphicsImageRenderer` 画出 180×180 的图标嵌进去，再经系统分享面板存到「文件」。
- **内购**：StoreKit 2，`Transaction.updates` 监听、恢复购买、本地 `SnapBox.storekit` 配置，Xcode 里不连 App Store Connect 也能跑通买断流程。
- **隐私**：没有网络请求、没有分析 SDK、没有账号；网址与设置只写在本机 `UserDefaults`。

## 工程结构

```
SnapBox/
├─ project.yml                     # XcodeGen 工程定义
├─ Resources/
│  ├─ Info.plist
│  ├─ SnapBox.storekit             # 本地内购配置（$0.99 终身）
│  └─ Assets.xcassets/             # AppIcon(1024) + AccentColor
├─ Sources/
│  ├─ SnapBoxApp.swift
│  ├─ Models/                      # ShortcutItem / Category / Palette / Symbols / StarterCatalog
│  ├─ Services/                    # ShortcutStore / StoreManager / WebClipBuilder
│  ├─ Support/                     # Color+Hex / WebClipIcon
│  └─ Views/                       # Home / Editor / WebClip / Guide / Settings / Paywall
├─ docs/                           # GitHub Pages：index / privacy-policy / support
├─ .github/workflows/build.yml     # macos-15 云端编译
└─ APP_STORE_GUIDE.md
```

## 上架前要做的三件事

1. 在 App Store Connect 建 App（Bundle ID `com.qgg.snapbox`），新建非消耗型内购 `com.qgg.snapbox.pro.lifetime`，价格选 $0.99，开启家人共享。
2. 把 `https://qinjiasu.github.io/SnapBox/privacy-policy.html` 与 `https://qinjiasu.github.io/SnapBox/support.html` 填进隐私政策网址与技术支持网址（仓库 Settings → Pages，Source 选 `main` 的 `/docs`）。
3. 用开发者账号签名后 Archive 上传，先走 TestFlight 自查，再提交审核（审核备注里说明「本 App 在本地生成 Web Clip 描述文件」，见 `APP_STORE_GUIDE.md`）。

GitHub Actions 每次 push 都会在 `macos-15` 上跑一次 Release 构建，先证明工程能编译，再谈打包。
