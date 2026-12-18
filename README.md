# SnapBox

把每天只打开一次的原生 App，换成一颗干净的网页图标。零后端、零账号、零追踪的 iOS 17+ SwiftUI 工具。

| | |
|---|---|
| Bundle ID | `com.qgg.snapbox` |
| 显示名称 | SnapBox |
| 最低系统 | iOS 17.0 |
| Swift | 5.0（Xcode 26 / macos-15 runner） |
| 工程生成 | XcodeGen（`project.yml`） |
| 内购 | `com.qgg.snapbox.pro.lifetime` · $0.99 一次买断（NonConsumable） |
| 免费额度 | 5 个自定义轻应用 · 3 个离线文件 |
| 支持邮箱 | suiyuangege@139.com |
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
- **隐私空间锁（Pro）**：4/6 位 PIN + Face ID / Touch ID，PIN 只以加盐 SHA-256 哈希存系统钥匙串；`scenePhase` 监听在切到后台 / 应用切换器时立刻盖模糊遮罩，回来需解锁。
- **合规离线媒体保存**：粘贴已获授权的 MP4 / M4A 直链或 HLS（`.m3u8`）播放列表，支持进度 / 取消；遇到 `EXT-X-KEY` 加密或 DRM 流直接拒绝，不内置任何网站专用脚本。
- **内置轻浏览器与媒体嗅探（Pro）**：`WKWebView` + 通用 JS 监听（`<video>/<audio>`、play 事件、XHR/fetch 与 resource timing），列出页面内公共 MP4 / M4A / HLS 资源供一键保存；跳过带 `mediaKeys` 的 DRM 元素。
- **离线文件库**：全部 / 视频 / 音频筛选，`AVPlayer` 本地预览，视频可保存到相册（仅添加权限）或通过系统分享导出到「文件」，支持删除；受隐私空间锁保护。
- **六件套标配**：☀️/🌙 日夜切换（跟随系统 / 白天 / 晚上）、中英双语（`zh-Hans` + `en` 完整 `Localizable.strings` 与 `InfoPlist.strings`）、`@Qgg1688` 入口、`suiyuangege@139.com` 反馈邮箱、纯自愿推荐分享、设置页「去评分」（`requestReview`）。
- **内购**：StoreKit 2，`Transaction.updates` 监听、恢复购买、本地 `SnapBox.storekit` 配置，Xcode 里不连 App Store Connect 也能跑通买断流程。
- **隐私**：没有分析 SDK、没有账号；网址与设置写在本机 `UserDefaults`，PIN 与开关在钥匙串，离线文件在应用沙盒；`PrivacyInfo.xcprivacy` 只声明 `UserDefaults`（CA92.1），不追踪、不收集任何数据。

## 工程结构

```
SnapBox/
├─ project.yml                     # XcodeGen 工程定义
├─ Resources/
│  ├─ Info.plist
│  ├─ PrivacyInfo.xcprivacy        # 隐私清单（UserDefaults CA92.1）
│  ├─ SnapBox.storekit             # 本地内购配置（$0.99 终身）
│  ├─ en.lproj/ · zh-Hans.lproj/   # Localizable.strings + InfoPlist.strings
│  └─ Assets.xcassets/             # AppIcon(1024) + AccentColor
├─ Sources/
│  ├─ SnapBoxApp.swift
│  ├─ Models/                      # ShortcutItem / Category / Palette / Symbols / StarterCatalog / OfflineMedia
│  ├─ Services/                    # ShortcutStore / StoreManager / WebClipBuilder / PrivacyLockStore / OfflineLibraryStore / DownloadManager / MediaLink
│  ├─ Support/                     # Color+Hex / WebClipIcon / L10n / Appearance / AppLinks / KeychainStore / BiometricAuth / BlurEffectView
│  └─ Views/                       # Home / Guide / Settings / Paywall / PrivacyLock / PrivacyLockSettings / MediaLibrary / MediaBrowser / …
├─ docs/                           # GitHub Pages：index / privacy-policy / support
├─ .github/workflows/build.yml     # macos-15 云端编译
└─ APP_STORE_GUIDE.md
```

## 上架前要做的三件事

1. 在 App Store Connect 建 App（Bundle ID `com.qgg.snapbox`），新建非消耗型内购 `com.qgg.snapbox.pro.lifetime`，价格选 $0.99，开启家人共享。
2. 把 `https://qinjiasu.github.io/SnapBox/privacy-policy.html` 与 `https://qinjiasu.github.io/SnapBox/support.html` 填进隐私政策网址与技术支持网址（仓库 Settings → Pages，Source 选 `main` 的 `/docs`）。
3. 用开发者账号签名后 Archive 上传，先走 TestFlight 自查，再提交审核（审核备注里说明「本 App 在本地生成 Web Clip 描述文件」，见 `APP_STORE_GUIDE.md`）。

GitHub Actions 每次 push 都会在 `macos-15` 上跑一次 Release 构建，先证明工程能编译，再谈打包。
