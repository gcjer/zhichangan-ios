# 智长安（Zhichangan）

面向长安汽车车主的个人远程控车项目。当前仓库包含 **iOS 原生版（SwiftUI）** 的完整源码、开发规划、GitHub Actions 构建流程与下载页；Android 版源码与逆向资料保留在本地工作区，未纳入公开仓库。

> 非长安汽车官方应用，仅用于个人车辆远程控制与学习交流。

## iOS 版下载

- **下载页（GitHub Pages）**：https://gcjer.github.io/zhichangan-ios/
- **直接下载未签名 IPA**：https://github.com/gcjer/zhichangan-ios/releases/latest/download/Zhichangan-unsigned.ipa
- **Release 与 SHA-256**：https://github.com/gcjer/zhichangan-ios/releases/latest

IPA 为未签名 arm64 构建，需要配合 AltStore / Sideloadly / 爱思助手等工具，使用自己的 Apple ID 签名后安装。免费 Apple ID 签名 7 天有效，到期重新签名即可。首次运行需在 iPhone「设置 → 通用 → VPN与设备管理」中信任证书。

## iOS 版功能（v1.0.0）

- 手机号 + 短信验证码登录（60 秒冷却）
- 粘贴 access_token / refresh_token / JSON 免短信登录
- Token 自动刷新（v1 / v3 接口兼容）
- 内置演示模式，无需账号即可体验完整界面
- 车辆列表、多车切换、实时车况、前台 30 秒自动刷新
- 右上角刷新主动下发 `UpCarCondition` 唤醒车辆上报
- 12 项快捷控车 + 全部指令 + 空调面板
- 6 位控车码 PIN（Keychain 加密保存）
- 账户安全验证（1004）：短信验证码 → 提交 → 自动继续原指令
- 车况全景：车门/车窗/门锁/后备箱/发动机/空调/油量/续航/胎压/电瓶/里程/灯光/空气质量/GPS 位置
- 车辆位置一键跳转 Apple 地图
- 操作日志与执行状态

## 项目结构

```text
.
├── ios-app/                  # iOS 原生 SwiftUI 工程（XcodeGen）
│   ├── project.yml           # Xcode 工程描述
│   └── Zhichangan/
│       ├── App/              # 入口与 AppModel
│       ├── Data/             # 模型、API、Keychain、RSA、指令表
│       ├── Views/            # 登录/首页/控车/车况/我的/弹层
│       └── Assets.xcassets/  # 图标与车辆图片
├── docs/
│   ├── IOS_PLAN.md           # iOS 版开发规划
│   ├── index.html            # GitHub Pages 下载页
│   └── archive/              # Android 逆向与接口报告
├── .github/workflows/ios.yml # macOS 构建、打包 IPA、发布 Release
├── android-app/              # Android 版源码（本地保留，不推送）
├── webapp/                   # 原型/更新服务（本地保留，不推送）
├── ca_work/ work/ suisui_work/ # 逆向分析资料（本地保留，不推送）
└── outputs/                  # 历史构建产物（本地保留，不推送）
```

## 本地构建（需要 macOS + Xcode）

```bash
brew install xcodegen
cd ios-app
xcodegen generate
xcodebuild -project Zhichangan.xcodeproj -scheme Zhichangan \
  -configuration Release -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO
```

GitHub Actions 会在 `macos-15` runner 上自动完成同样流程，并在推送 `v*` 标签时创建 Release。

## 安全说明

- 登录 Token、refresh_token、控车码 PIN 仅保存在 iOS Keychain。
- 控车请求使用官方 v3 链路：`createPinVerifyCode` → v2 公钥 → RSA-OAEP(SHA-256) 加密完整 JSON → `v3/control/execute` → 轮询 `getControlInfo`。
- 仓库不包含签名证书、描述文件、账号 Token 或用户手机号。

## 文档

- [iOS 版开发规划](docs/IOS_PLAN.md)
- [Android App 框架报告](docs/archive/android_app_framework_report.md)
- [远程控制接口报告](docs/archive/remote_control_api_report.md)
- [车况字段说明](docs/archive/CAR_DATA_FIELDS.md)
