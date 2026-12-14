# SnapBox（轻应用盒）App Store 上架全套指引

> Bundle ID：`com.qgg.snapbox` ｜ 内购：`com.qgg.snapbox.pro.lifetime`（$0.99 NonConsumable） ｜ 支持邮箱：gegesuiyuan@gmail.com ｜ X：[@Qgg1688](https://x.com/Qgg1688)

---

## 一、商店元数据（可直接复制）

- **App 名称**：SnapBox 轻应用盒
- **英文名称**：SnapBox: Web App Launcher
- **副标题（30 字符内含空格）**：把臃肿 App 换成主屏图标
- **主要类别**：工具（Utilities）
- **次要类别**：效率（Productivity）
- **主语言**：简体中文（建议再加英语本地化）
- **年龄分级**：4+（无任何受限内容）
- **关键词（≤100 字符）**：
  `轻应用,网页快捷方式,桌面图标,存储空间,网址收藏,启动器,书签,浏览器,清理存储,Safari`
- **英文关键词**：
  `web app,launcher,home screen,webclip,shortcut,bookmark,storage,utility,safari`

### 宣传文本（Promotional Text，170 字符内）

```text
手机只有 128G？把每天只打开一次的原生 App 换成 SnapBox 里的一张卡片：
不占存储、不驻后台、不偷跑电量。还能一键生成本地桌面图标，主屏照样一颗一颗。
```

### 描述（Description）

```text
SnapBox 是一个「轻应用盒子」：把那些每周只用几次、却占着几个 GB 的 App，换成网页快捷方式收进盒子里。

【为什么要用】
• 不占存储：网页版没有随包资源，装二十个也只占几百 KB。
• 不驻后台：不会在后台刷新、不会推送广告、不偷跑电量。
• 不丢登录：轻应用在 Safari 视图里打开，登录状态和 Safari 共用，不用重新输密码。

【功能】
1. 收纳盒：预置 AI 工具、Web3 看板、行情、资讯等 28 张卡片，按分类筛选，按名称或网址搜索。
2. 随心自定义：名称、网址、分类、60 个图标、10 组配色，想怎么排就怎么排。
3. 一键打开：点卡片即在应用内 Safari 打开；也能长按选择用系统 Safari 打开。
4. 桌面图标（Pro）：在本机生成 .mobileconfig 描述文件，把任意网站变成主屏幕图标，可自定义名称与全屏显示。
5. 干净到底：不注册、不上传、不追踪，所有网址与设置只存在这台手机上。

【Pro 终身版】
一次买断 $0.99（¥6.00），不订阅、不续费：
• 无限自定义轻应用（免费版 5 个）
• 全部图标配色
• .mobileconfig 桌面图标导出
• 支持家人共享

【说明】
SnapBox 不是浏览器，它只是帮你整理网址、并把网址交给系统 Safari 打开；网页内容、登录与数据由对应网站提供。
```

### 审核备注（App Review Notes，非常重要）

```text
1) 本 App 是纯本地工具，没有任何服务器请求，也不需要登录。
2) 主功能一：整理用户自己添加的网页地址，点击后使用系统 SFSafariViewController 打开（不是自建浏览器内核，不抓取网页内容）。
3) 主功能二（Pro）：在设备本地生成 Apple 配置描述文件（com.apple.webClip.managed），用于把网页放到主屏幕。文件只包含 Label / URL / FullScreen / Icon，由用户通过系统分享面板自行保存与安装，App 不上传、不代装。
   测试路径：任意卡片长按 →「生成桌面图标」→「生成并分享 .mobileconfig」；未购买 Pro 时会显示购买页，可用 StoreKit 沙盒账号购买后重试。
4) 内购只有一个非消耗型商品 com.qgg.snapbox.pro.lifetime（$0.99），恢复购买在 设置 › 购买 › 恢复购买。
5) App 不请求相册、相机、麦克风、通讯录、定位等权限。
```

---

## 二、内购配置（App Store Connect › 我的 App › App 内购买项目）

- **类型**：非消耗型项目（Non-Consumable）
- **引用名称**：SnapBox Pro Lifetime
- **产品 ID**：`com.qgg.snapbox.pro.lifetime`
- **价格**：Tier 1（$0.99 / ¥6.00 / HK$8.00）
- **家人共享**：开启
- **审核截图**：截 Pro 购买页即可
- **本地化**：
  - 中文（简体）：SnapBox Pro 终身版 —— 无限自定义轻应用、全套图标配色，以及本地生成 .mobileconfig 桌面图标文件。
  - English (US): SnapBox Pro Lifetime — Unlimited shortcuts, the full icon palette and local .mobileconfig home-screen icon export.

> 工程里的 `Resources/SnapBox.storekit` 已按同样参数写好，Xcode 里用 StoreKit Configuration 就能跑通购买、恢复与「已购买」状态，不必先等 App Store Connect 审核通过。

---

## 三、合规网址（部署 GitHub Pages 后即生效）

- 隐私政策：`https://qinjiasu.github.io/SnapBox/privacy-policy.html`
- 技术支持：`https://qinjiasu.github.io/SnapBox/support.html`
- 落地页：`https://qinjiasu.github.io/SnapBox/`

仓库 Settings → Pages → Source 选 `main` 分支 `/docs` 目录，三个页面即全球可访问，0 成本。

---

## 四、App 隐私（App Privacy）怎么填

选择「**不收集数据**」（Data Not Collected）。

理由（内部留档，不必填进表单）：

- 无账号、无网络请求、无第三方 SDK、无广告标识符。
- 用户添加的网址与偏好只写入本机 `UserDefaults`，卸载即删。
- 生成的 `.mobileconfig` 只写在 App 沙盒的临时目录，经系统分享面板交给用户。

---

## 五、截图与预览

建议 6.7"（iPhone 16 Pro Max）与 6.1" 各一套，5 张：

1. 盒子首页（28 张卡片 + 分类筛选）——"把 20 个 App 装进一个盒子"
2. 搜索/分类筛选 ——"三个字就能找到那个网站"
3. 编辑页（图标与配色）——"图标、颜色、名字都由你定"
4. 桌面图标预览页 ——"一键生成主屏图标"
5. 设置页（Pro 状态、@Qgg1688）——"不注册、不上传、不追踪"

预览视频可选；若要录，用 iPhone 录屏即可（工程为纯 SwiftUI，无外部依赖）。

---

## 六、不能忘的两条审核风险

1. **Guideline 4.2（最低功能）**：单纯「网址列表」可能被判功能过薄。本工程已用三点化解——本地数据持久化与自定义、`SFSafariViewController` 的真实打开体验、以及本地描述文件生成；审核备注里要明确写出来。
2. **描述文件（.mobileconfig）**：Apple 允许 App 生成描述文件交用户自行安装，但不能代装、不能引导关闭系统安全提示。工程里只走系统分享面板，文案里也写「未签名提示属于正常」，不要写「一键跳过验证」。

---

## 七、免 Mac 云端编译与上架流程

1. 把本目录推到 GitHub（`@Qinjiasu`），每次 push 都会触发 `.github/workflows/build.yml`：在 `macos-15` 上装 XcodeGen → 生成工程 → Release 编译模拟器架构，顺带校验 `SnapBox.storekit` 与 `Info.plist`。
2. 想直接从 Actions 出 `.ipa`，再加一个 job：`xcodebuild archive` + `-exportArchive`，需要预先把证书 `.p12`、描述文件与 App Store Connect API Key 存进 Secrets（`BUILD_CERTIFICATE_BASE64`、`P12_PASSWORD`、`PROVISIONING_PROFILE_BASE64`、`APPSTORE_API_KEY_ID`、`APPSTORE_ISSUER_ID`、`APPSTORE_API_PRIVATE_KEY`）。
3. 上传后在 App Store Connect 走 TestFlight 自测，确认：购买、恢复购买、描述文件生成与安装、删除描述文件都正常。
4. 提交审核时，把上面的「审核备注」原样粘进 App Review Information。

---

## 八、发布后可以做的迭代（不影响本次提交）

- 卡片拖拽排序、文件夹分组。
- 支持导入/导出盒子（JSON），方便换机。
- 桌面图标支持自定义图片（相册选图 → 画进 PNG → 嵌入描述文件）。
- 按使用频率自动排序（仅本地统计）。
