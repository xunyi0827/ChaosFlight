# 胡闹客舱 ChaosFlight ✈️

一个人撑起整架飞机的单人 iOS 小游戏，灵感来自《胡闹航班 / Dear Passengers》的机组协作玩法，做成了适合一个人玩的版本。**真 3D 版**：Apple 原生 SceneKit 低多边形卡通客舱（3D 座椅/乘客/驾驶舱/餐车/行李架，各地图 3D 窗外风景、云朵飘过、气流抖动、姿态倾斜），无外部引擎和第三方素材。操作极简：**点 3D 乘客就自动送达**（射线检测 + 最近乘客兜底，小屏也好点）。

![截图待补充](docs/screenshot.png)

## 玩法

- **选地图**（4 张，各有风景和玩法偏向）：
  - 🏝️ 海岛度假线 — 海面沙滩棕榈，乘客超爱喝饮料
  - 🏔️ 雪山极地线 — 雪山极光，乘客爱毛毯，气流更频繁
  - 🌃 城市夜航线 — 夜空城市灯火，乘客爱吃餐食，闹事多一点
  - 🌵 沙漠绿洲线 — 沙丘落日仙人掌，行李和火情事件更多
- **选难度**（每张地图都有四档，点难度直接起飞）：简单（90 秒）/ 普通（150 秒）/ 困难（180 秒）/ 疯狂（210 秒），影响需求频率、乘客耐心、事件频率和报酬倍率
- **多语言**：应用内可切换 20 种语言（默认跟随系统）：简体中文、繁體中文、English、日本語、한국어、Español、Français、Deutsch、Português、Русский、العربية（RTL）、हिन्दी、Bahasa Indonesia、Tiếng Việt、ภาษาไทย、Italiano、Nederlands、Türkçe、Polski、Українська
- 客舱里 12 名卡通乘客随机冒出需求气泡：餐食🍱 / 饮料🥤 / 毛毯🧣 / 安抚💬，头顶耐心条倒数，超时发火扣满意度
- **突发事件**：🌪️ 气流颠簸（画面抖动、耐心双倍消耗）、🧳 行李掉落、🔥 小火情、😤 乘客闹事
- **驾驶元素**：飞机姿态会漂移，用左右大按钮修正，保持在绿色安全区
- 降落结算：评星（1–3 ⭐）、报酬、得分、最高连击、事件处理数；满意度或机体归零则航班失败

## 操作（一步搞定）

| 动作 | 操作 |
| --- | --- |
| 满足乘客需求 | 点冒气泡的乘客（或气泡本身），餐车自动送对应物品，不用选道具 |
| 行李掉落 | 点一下那个座位塞回去 |
| 小火情 | 点着火的座位 3 下灭火 |
| 乘客闹事 | 点他一下安抚 |
| 修正姿态 | 点底部「◀ 左压 / 右压 ▶」大按钮 |

底部餐车栏只是展示当前有多少乘客在等什么，不需要点它。

## 构建

项目用 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 生成 Xcode 工程，纯 SwiftUI，无第三方依赖，最低 iOS 17。

### 本地构建（需要 Mac + Xcode）

```bash
brew install xcodegen
xcodegen generate
open ChaosFlight.xcodeproj
```

### GitHub Actions 云编译（出未签名 IPA）

仓库自带 `.github/workflows/build-ipa.yml`：push 到 `main` 或手动触发 workflow 后，会在 macOS runner 上用 XcodeGen 生成工程、无签名编译，并打包出 `ChaosFlight-unsigned.ipa` 作为 artifact 下载。

未签名 IPA 不能直接安装，需要用自己的证书签名，例如：

- **轻松签 / SideStore / AltStore** 等自签工具导入 IPA 后签名安装
- 或在 Xcode 里用自己的 Apple ID 重新签名运行

## 项目结构

```
ChaosFlight/
├── ChaosFlightApp.swift   # App 入口
├── Models.swift           # 需求/事件/难度/地图等模型
├── GameEngine.swift       # 游戏主循环与规则
├── ContentView.swift      # SwiftUI 界面（菜单/HUD/结算/语言/广告占位）
├── Scene3D.swift          # SceneKit 3D 客舱/乘客/地图风景/点选检测
├── Localization.swift     # 20 种语言文案表
├── Ads.swift              # 广告位预留（AdConfig / AdManager 协议 / 占位实现）
└── Assets.xcassets/       # App 图标
project.yml                # XcodeGen 工程定义
```

## 广告位预留

目前只是占位，**没有接真实广告 SDK**（还没有广告账号/App ID），不含跟踪权限弹窗：

- **横幅**：菜单页和结算页底部各一个 320×50 占位区，游戏中不放，避免误触
- **激励视频**：结算页「看广告报酬翻倍」、失败时「看广告复活继续」，点击后是明说的占位倒计时模拟，不假装真广告
- **插屏**：每 3 局回菜单触发的接口已预留，默认关闭（`AdConfig.interstitialEnabled`）

以后接入 AdMob / 穿山甲等 SDK 的步骤：

1. 在 `ChaosFlight/Ads.swift` 的 `AdConfig` 里填真实广告位 ID（现在是 `ca-app-pub-XXXX/...` 假值），打开对应开关
2. 写一个遵循 `AdManager` 协议的真实实现（加载/展示激励视频与插屏），替换 `AdService.manager`
3. 横幅把 `AdBannerView` 换成 SDK 的横幅视图；UI 层其余代码不用改
4. 接入真实广告后按需补 ATT 跟踪授权和隐私说明

## License

[MIT](LICENSE) © 2026 xunyi0827
