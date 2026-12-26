# 智长安 iOS 版开发规划

> 版本：v1.0（首个 iOS 版本）  
> 目标设备：iPhone，iOS 16.0 及以上  
> 技术栈：原生 SwiftUI + URLSession async/await + Keychain + Security.framework（无第三方依赖）

## 1. 产品目标

把 Android 版「智长安」的核心控车链路完整搬到 iPhone：

```text
手机号 + 短信验证码登录（或粘贴 Token）
        ↓
获取账号车辆列表并选择车辆
        ↓
查看实时车况（车门/车窗/门锁/后备箱/发动机/空调/油量/续航/胎压/电瓶/里程/位置）
        ↓
输入 6 位控车码 PIN
        ↓
下发远程控制指令（解锁/锁车/车窗/天窗/寻车/启动/熄火/闪灯/空调等）
        ↓
轮询车端回执 → 刷新车况
```

定位：个人自用、轻量、聚焦控车的 iOS 原生工具。视觉延续 Android 6.5.14 的浅色 iOS 风格：冷灰蓝画布、纯白圆角卡片、单一系统蓝强调色，不使用渐变、光晕和玻璃重阴影。

## 2. V1 范围

### 2.1 必须包含

- **登录**
  - 手机号 + 短信验证码登录
  - 发送验证码 60 秒冷却（仅服务端成功下发后计时）
  - 粘贴 access_token / refresh_token / JSON 免短信登录
  - Token 到期前自动刷新（同时兼容 v1 / v3 刷新接口）
  - 演示模式（无需账号，查看完整界面与模拟控车）
- **车辆**
  - 获取 CHANGAN 品牌车辆列表
  - 多车切换并记住上次选择
  - 车辆在线/离线、锁车/驻车状态
  - 首页 30 秒前台静默刷新
  - 右上角刷新按钮主动下发 `UpCarCondition` 唤醒车辆上报并轮询回执
- **车况**
  - 车门 / 车窗 / 门锁 / 后备箱 / 机盖 / 天窗 / 发动机 / 空调
  - 油量 / 续航 / 油耗 / 电瓶电压 / 总里程 / 车内温度 / 车外温度
  - 四轮胎压与胎压报警
  - 灯光、ABS、气囊、车身稳定、机油压力、钥匙电量
  - PM2.5 / 车内空气质量
  - GPS 位置（经纬度 + 一键跳转 Apple 地图）
- **控车**
  - 12 项快捷指令：解锁、锁车、开窗、关窗、留缝、天窗翘起、天窗全开、关天窗、寻车、启动、熄火、闪灯
  - 全部指令列表（车门/车窗/天窗/发动机/空调/灯光/拍照/舒适/新能源）
  - 空调面板：16–30°C、1–7 档风量、开启/关闭
  - 6 位控车码 PIN 键盘；PIN 使用 Keychain 加密保存，可手动清除
  - 控车码错误（code 21）自动清除并重新弹出
  - 账户安全验证（code 1004）：短信验证码 → 提交 → 自动继续原指令
  - 指令执行状态与操作日志
- **我的**
  - 账号信息、车辆切换、控车码状态/清除
  - 检查更新（跳转 GitHub Releases）
  - 退出登录（清除 Keychain 会话与 PIN）
- **安全**
  - Token / refresh_token / PIN 全部存入 iOS Keychain
  - 控车请求使用官方 v3 链路：`createPinVerifyCode` + v2 公钥 + RSA-OAEP(SHA-256) 加密完整 JSON + 轮询 `getControlInfo`
  - 不在日志、源码、UserDefaults 中保存敏感凭据

### 2.2 暂不包含（后续版本）

- 桌面 Widget / Live Activity / 快捷指令
- 后台保活与车况推送通知
- 自动任务（规则引擎）
- 车外拍照、行程轨迹、操作记录详情
- 开放平台 OAuth 空调通道（V1 先走 v3 官方通道，失败自动提示）
- 应用内 IPA 下载安装（iOS 受签名限制，V1 由 Releases 页面 + 签名工具安装）

## 3. 技术架构

```text
Zhichangan/
├── App/
│   ├── ZhichanganApp.swift      # @main 入口
│   └── AppModel.swift           # @MainActor ObservableObject 全局状态与业务编排
├── Data/
│   ├── Models.swift             # CarInfo / CarStatus / LoginResult / ControlLog
│   ├── ApiClient.swift          # 长安 v1/v3 接口 + 错误码
│   ├── RsaCrypto.swift          # SPKI 公钥解析 + RSA-OAEP SHA-256
│   ├── KeychainStore.swift      # Keychain 会话与 PIN 存储
│   ├── CommandCatalog.swift     # 指令表与分组
│   └── DemoData.swift           # 演示车辆/车况
├── Views/
│   ├── LoginView.swift
│   ├── RootView.swift           # 4 Tab + 自动刷新
│   ├── HomeView.swift
│   ├── ControlView.swift
│   ├── StatusView.swift
│   ├── ProfileView.swift
│   ├── PinSheet.swift
│   ├── ACSheet.swift
│   ├── AllCommandsView.swift
│   ├── SecuritySheet.swift
│   └── Components.swift / Theme.swift
└── Assets.xcassets
```

### 3.1 状态管理

- 单例式 `@MainActor final class AppModel: ObservableObject`，通过 `.environmentObject` 注入。
- 业务方法全部 `async`，UI 通过 `Task { await model.xxx() }` 触发。
- 登录会话、车辆选择、车况、控车日志、弹层状态均集中在 `AppModel`，避免视图各自持有网络状态。
- 自动刷新使用 `.task` + `Task.sleep`，离开首页或退到后台自动停止。

### 3.2 网络层

- `ApiClient` 使用 `URLSession.shared`，`async/await` + `JSONSerialization`，零第三方依赖。
- 统一处理：
  - `vcs-app-id` / `X-Requested-With` / `User-Agent` 请求头
  - 表单 `application/x-www-form-urlencoded` 编码
  - HTTP 状态码、业务 `code/success`、空响应与超时错误
  - `ApiError` 保留业务 code（21 控车码错误、1004 安全验证、token 过期等）
- 接口对照 Android `ChanganV3Api`：
  - 短信：`POST /api/sms/sendAuthcode`
  - 登录：`POST /app2/api/oauth2login/token/stageOne`
  - 刷新：`GET /cac/api/v1/oauth2/refresh_token`（失败回退 `/cac/api/v3/oauth2/refresh_token`）
  - 车辆：`GET /app2/api/user/cars?type=0`
  - 车况：`POST /app2/api/car/data`
  - PIN 校验码：`POST /app2/api/control/createPinVerifyCode`
  - 控车公钥：`GET /app2/api/v2/security/key`
  - 控车执行：`POST /app2/api/v3/control/execute`
  - 执行结果：`POST /api/car/getControlInfo`
  - 安全验证短信：`POST /app2/api/code/cac/sms`
  - 安全验证提交：`POST /api/car/controlAuth`

### 3.3 加密

- iOS Security.framework 的 `SecKeyCreateWithData` 需要 PKCS#1 公钥；服务端返回 X.509 SubjectPublicKeyInfo，需在 `RsaCrypto` 中解析 DER：
  1. 跳过外层 SEQUENCE
  2. 跳过 AlgorithmIdentifier
  3. 取 BIT STRING 内容（去掉 unused-bits 字节）得到 PKCS#1 DER
- 使用 `.rsaEncryptionOAEPSHA256`（SHA-256 + MGF1-SHA-256）加密控车 JSON，Base64 后作为 `s` 参数提交。
- 加密失败直接抛出可读错误，不静默降级明文。

### 3.4 构建与发布

当前开发机为 Linux，无 Xcode / iOS SDK，因此采用 GitHub Actions 的 `macos-15` runner 构建：

1. `brew install xcodegen`
2. `xcodegen generate` 生成 `Zhichangan.xcodeproj`
3. `xcodebuild -project ... -scheme Zhichangan -configuration Release -sdk iphoneos CODE_SIGNING_ALLOWED=NO`
4. 将 `.app` 打入 `Payload/` 并压缩为 `Zhichangan-unsigned.ipa`
5. 上传 Actions artifact；打 `v*` 标签时自动创建 GitHub Release 并附上 IPA 与 `ios-update.json`
6. `docs/` 部署到 GitHub Pages 作为下载与安装说明页

> 说明：未签名 IPA 无法直接点击安装，需要使用 AltStore / Sideloadly / 爱思助手等工具，配合自己的 Apple ID 签名后安装；免费 Apple ID 签名有效期为 7 天，到期需重新签名。仓库不包含任何签名证书或描述文件。

## 4. 开发阶段

| 阶段 | 内容 | 交付物 |
|---|---|---|
| P0 整理 | 清理 core dump、梳理项目结构、输出本规划 | 项目 README + 本规划 |
| P1 骨架 | XcodeGen 工程、主题、数据模型、API 客户端、Keychain、RSA | 可编译的空壳工程 |
| P2 登录/车库 | 短信/Token 登录、车辆列表、车况解析、演示模式 | 可登录并看到车况 |
| P3 控车 | PIN 键盘、v3 控车、轮询、1004 安全验证、空调 | 核心控车链路可用 |
| P4 界面 | 首页/控车/车况/我的、全部指令、日志、地图跳转 | 完整 V1 界面 |
| P5 构建 | GitHub Actions macOS 构建、Release、Pages 下载页 | IPA 下载地址 |

## 5. 验收标准

- GitHub Actions 在 `macos-15` 上成功编译并产出 arm64 未签名 IPA。
- IPA 内 `Payload/Zhichangan.app` 包含可执行文件、Info.plist、Assets.car，bundle id 为 `com.gcjer.zhichangan`。
- 演示模式下可完整浏览 4 个 Tab、输入 PIN、模拟解锁/锁车。
- 真实账号流程与 Android 版接口参数一致，敏感信息仅保存在 Keychain。
- Release 提供固定下载地址，Pages 提供安装说明与校验信息。
