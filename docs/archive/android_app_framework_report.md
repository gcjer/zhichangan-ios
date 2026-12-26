# 安卓 App 框架报告

## 项目代号：逸动智控（暂定）

面向 22 款长安逸动 PLUS 尊贵版车主的个人远程控车 Android App。基于已经验证通过的网页端接口与流程，重构为原生 Android 应用。

> 本报告先确定产品范围、技术架构、界面框架与开发阶段；确认后再进入编码阶段，分阶段交付。

---

## 1. 项目目标

### 1.1 核心目标

做一个**原生 Android App**，完成以下完整链路：

```text
手机号 + 短信验证码登录
        ↓
获取账号下的车辆列表
        ↓
查看车辆档案与实时车况
        ↓
输入控车码 PIN
        ↓
下发远程控制指令
        ↓
轮询指令执行状态
        ↓
自动刷新车辆状态
```

### 1.2 产品定位

- 个人自用工具型 App
- 浅色高端风格，强调「通透、克制、精致」
- 不做成官方 App 的复刻，而是更聚焦、更轻量、更顺手的控车面板
- 账号仅支持用户本人车辆，不涉及分享车辆、蓝牙钥匙、车友社区、商城等复杂业务

### 1.3 第一版范围（V1）

必须包含：

- 手机号 + 短信验证码登录
- 登录态本地安全保存
- 获取 CHANGAN 品牌车辆列表
- 单选车辆 / 多车切换
- 车辆信息卡片
- 车辆状态卡片：车门、门锁、车窗、后备箱、引擎盖、天窗、发动机、空调、油量、续航、胎压、电瓶电压、里程、温度、位置
- 控车码 PIN 输入（会话内有效）
- 常用远程控制：
  - 解锁 / 闭锁
  - 打开 / 关闭后备箱
  - 打开车窗 / 车窗留缝 / 关闭车窗
  - 天窗起翘 / 关闭天窗
  - 鸣笛 / 闪灯 / 闪灯+鸣笛
  - 远程启动 / 远程熄火
- 高级命令 + 额外参数 JSON 面板
- 指令执行轮询
- 执行成功自动刷新车况
- 账户安全校验（1004）短信验证流程
- 操作记录（本地内存 / 本地缓存）
- 退出登录

V1 暂不包含：

- 蓝牙钥匙 / 近场控车
- 车辆分享 / 授权管理
- 设置 / 修改控车码
- 实名认证
- 商城、社区、消息中心
- 多品牌适配
- 桌面 Widget / 手表端

> 后续版本可扩展：自动刷新车况、定时任务、桌面快捷方式、Widget、多车场景、主题切换等。

---

## 2. 技术选型

### 2.1 推荐技术栈

| 层级 | 技术方案 | 说明 |
|---|---|---|
| 语言 | Kotlin 2.x | Android 原生主流语言 |
| UI | Jetpack Compose + Material 3 | 更适合做高级、自定义的浅色界面与动效 |
| 架构 | MVVM + Repository | 结构清晰，便于逐步扩展 |
| 异步 | Coroutines + Flow / StateFlow | 处理接口请求、轮询、UI 状态 |
| 网络 | OkHttp + kotlinx.serialization | 不依赖 Retrofit 也能精准控制 query 参数与动态 JSON |
| 本地存储 | DataStore Preferences + Android Keystore 加密 | 保存 token、手机号、车辆选择等 |
| 导航 | Navigation Compose | 登录页、主页面、底部导航 |
| 图片 / 图标 | Compose Vector / 内置矢量图标 | 不依赖网络素材，风格统一 |
| 构建 | Gradle + Android SDK 34 | 与当前环境匹配 |

### 2.2 选择原生 Compose 的理由

- 高级 UI 需要自定义渐变、玻璃卡片、状态环、动效、底部弹层
- Compose 开发效率高、状态驱动清晰
- 相比 WebView 封装，原生体验更顺滑，启动更快
- 后续做桌面 Widget、PWA 之外的安卓特性更自然

### 2.3 最低系统版本

- `minSdk = 26`（Android 8.0）
- `targetSdk = 34`
- 推荐测试设备：Android 11+ 真机 / 模拟器

---

## 3. 总体架构

```text
┌──────────────────────────────────────────────┐
│                Presentation                  │
│  Compose Screens / Components / Theme / Nav  │
│  LoginScreen / HomeScreen / ControlScreen     │
│  ProfileScreen / PinKeypadSheet / Dialogs     │
└──────────────────────┬───────────────────────┘
                       │ StateFlow / UI Events
┌──────────────────────▼───────────────────────┐
│                 ViewModel                    │
│  LoginViewModel / HomeViewModel /            │
│  ControlViewModel / ProfileViewModel         │
└──────────────────────┬───────────────────────┘
                       │ suspend / Flow
┌──────────────────────▼───────────────────────┐
│                   Domain                     │
│  Models / Repository Interfaces / UseCases    │
│  LoginUseCase / GetCarsUseCase /             │
│  GetCarStatusUseCase / SendControlUseCase    │
└──────────────────────┬───────────────────────┘
                       │
┌──────────────────────▼───────────────────────┐
│                    Data                      │
│  ApiClient (OkHttp + JSON)                   │
│  AuthRepository / CarRepository /            │
│  ControlRepository / SecureTokenStore        │
│  Local Settings DataStore                    │
└──────────────────────┬───────────────────────┘
                       │ HTTPS
┌──────────────────────▼───────────────────────┐
│         长安汽车服务 (m.iov.changan.com.cn)     │
│  /app2/api/user/login/code                   │
│  /app2/api/oauth2login/token/stageOne        │
│  /app2/api/v2/user/cars-by-brand-code        │
│  /app2/api/car/data                          │
│  /app2/api/security/key                      │
│  /app2/api/control/createPinVerifyCode       │
│  /app2/api/control/execute                   │
│  /api/car/getControlInfoByTaskId             │
│  /app2/api/code/cac/sms                      │
│  /app2/api/control/auth                      │
└──────────────────────────────────────────────┘
```

### 3.1 设计原则

1. **简单清晰**：不做过度分层，但每个模块职责明确
2. **接口稳定**：接口地址、请求头、参数拼接集中管理
3. **安全第一**：token 加密存储，PIN 不落盘
4. **可恢复**：网络异常、token 过期、账户安全验证都有明确 UI 引导
5. **视觉统一**：所有页面使用同一套颜色、圆角、间距、字体与动效规范

---

## 4. 工程结构规划

```text
app/src/main/java/com/yourname/changanremote/
├── MainActivity.kt
├── ChanganRemoteApp.kt
├── core/
│   ├── config/ApiConfig.kt
│   ├── network/
│   │   ├── ApiClient.kt
│   │   ├── ApiHeaders.kt
│   │   ├── ApiResult.kt
│   │   └── ErrorMapper.kt
│   ├── security/
│   │   ├── SecureTokenStore.kt
│   │   ├── RsaPinEncryptor.kt
│   │   └── KeystoreHelper.kt
│   └── ui/
│       ├── theme/Color.kt
│       ├── theme/Theme.kt
│       ├── theme/Type.kt
│       ├── theme/Shape.kt
│       └── components/
├── data/
│   ├── model/
│   │   ├── LoginResult.kt
│   │   ├── CarInfo.kt
│   │   ├── CarStatus.kt
│   │   ├── ControlCommand.kt
│   │   └── ControlTask.kt
│   ├── repository/
│   │   ├── AuthRepositoryImpl.kt
│   │   ├── CarRepositoryImpl.kt
│   │   └── ControlRepositoryImpl.kt
│   └── local/
│       └── SettingsStore.kt
├── domain/
│   ├── repository/
│   │   ├── AuthRepository.kt
│   │   ├── CarRepository.kt
│   │   └── ControlRepository.kt
│   └── model/
├── ui/
│   ├── login/
│   ├── home/
│   ├── control/
│   ├── profile/
│   └── components/
└── navigation/
    └── AppNavHost.kt
```

---

## 5. 界面与视觉框架（照抄参考图 HondaDash 风格）

### 5.0 总原则

- 严格复刻参考图的**版式比例、卡片质感、字号层级、留白、胶囊按钮、悬浮底部导航**
- 业务内容全部替换为长安逸动 PLUS 远程控车
- 不复刻 HondaDash 的名称、Logo 和具体文案
- 浅色高级、干净、通透、轻科技感
- 首页是最重要的视觉门面，打开就有「高级车机 App」的感觉

### 5.1 视觉基因（完全对齐参考图）

| 元素 | 规范 |
|---|---|
| 页面背景 | 浅蓝紫白渐变：顶部 `#E6ECF9` → 底部 `#F5F6FB`，左上叠淡蓝光斑 `#DCE7FF`，右上叠淡紫光斑 `#E9E3FF` |
| 卡片 | 大圆角 **30–32dp**，白色半透明 `#FFFFFFD9`，1dp 白色高光描边，柔和蓝灰阴影 `rgba(47,75,140,0.10)` |
| 卡片内边距 | 22–24dp；卡片间距 16–18dp；页面左右边距 20dp |
| 标题字体 | 系统无衬线 / SF Pro 风格，字重 700–900，轻微负字距 |
| 页面大标题 | 黑色 `#14171F`，30–34sp，极粗 |
| 问候语 | 参考「早上好，骑士。」→ 改为「早上好，车主。」；蓝色 `#405FB8`，34–38sp，粗体 |
| 胶囊标签 | 圆角 999dp，浅蓝灰底 `#DFE6F2` 或白色半透明，深灰蓝文字 |
| 主按钮 | 全宽胶囊，圆角 999dp，高 62–68dp；蓝色渐变 `#3F7BFF → #7A7CFF`；白色 18–20sp 粗体 + 闪电图标；柔和蓝色投影 |
| 列表卡片 | 区块标题左侧蓝色竖条 `#3F6BFF`；行内图标 20sp + 标题 16–18sp + 右侧数值粗体 + `>` 箭头 |
| 悬浮底部导航 | 距离底部 16dp 的胶囊容器，白色 85% + 模糊，轻阴影；选中项为浅蓝胶囊 `#DCE6FF` 描边 `#A9C0FF`，图标/文字蓝色 `#3F6BFF`；未选中灰 `#8A93A6` |
| 状态颜色 | 成功/就绪绿 `#3DBE73`；警告橙 `#D98A0B`；危险红 `#E5484D`；主蓝 `#3F6BFF`；辅助青 `#0FB89A` |
| 主文字 | `#14171F` |
| 次要文字 | `#6F7789` |
| 分割线 | `#E7ECF5` |

### 5.2 首页 HomeScreen（1:1 复刻参考图结构）

从上到下：

#### 1）顶部品牌行
- 左侧：`逸动智控.`（黑色 28–30sp 特粗，句点保留高级感）
- 右侧：日期胶囊，例如 `12月22日 · 周二`（浅蓝灰半透明胶囊，12–13sp）

#### 2）大问候语
- 动态时段：
  - 早上：`早上好，车主。`
  - 下午：`下午好，车主。`
  - 晚上：`晚上好，车主。`
- 蓝色粗体 34–38sp，左对齐，留出呼吸感

#### 3）车辆 Hero Card（参考图核心卡片）
白色大圆角卡片，内部结构严格参考图：

- 第一行：
  - 左侧小字：`当前车型 · 尊贵型 2022款`
  - 右侧胶囊：`在线` / `已连接`（来自 `deviceStatus`）
- 第二行：
  - 左侧：`长安逸动` 小号粗体 + **`PLUS`** 超大号特粗 34–36sp
  - 右侧：`| 2022` 灰色
- 下半部分：
  - 左侧状态：绿色圆点 + `准备就绪`（或 `已锁车` / `车辆在线`）
  - 左侧 3–4 行 label/value：
    - `车牌`　苏X·XXXXX
    - `VIN`　LS5A2DKR8NA036566（可脱敏显示）
    - `设备`　在线 / 休眠
    - `续航`　317 km（或车锁状态）
  - 右侧：车辆渲染图
    - 优先使用车辆接口返回的 `img` 字段，用 Coil 加载
    - 无图时使用内置浅色车辆轮廓 / 3D 感剪影兜底
    - 图片底部对齐并向右下轻微溢出，参考图车辆压在卡片右下角的感觉
- 交互：
  - 点击车辆名称 / 顶部区域：打开多车切换底部弹层
  - 点击卡片其他区域：进入车辆详情或刷新车况
  - 右滑 / 下拉刷新车况

#### 4）主操作卡片
参考图 CarPlay 卡片：

- 大标题：`远程控车`（28–30sp 黑色特粗）
- 副标题：`输入控车码后，控制车辆门锁、车窗与后备箱`（13–14sp 灰色）
- 全宽蓝色渐变胶囊按钮：
  - 闪电图标 + `启动控车`
  - 点击进入「控车」Tab；如果当前会话没有 PIN，则直接弹出 PIN 安全键盘

#### 5）车辆状态列表卡片
参考图「显示设置」卡片：

- 区块标题：左侧蓝色竖条 + `车辆状态`
- 列表行（白色圆角卡片内，每行高 56–60dp）：
  - 车门 / 车窗：`全部关闭 >`
  - 后备箱：`已关闭 >`
  - 发动机：`已熄火 >`
  - 空调：`已关闭 >`
  - 油量 / 续航：`20.0L · 317km >`
  - 胎压：`232 / 230 / 230 / 230 kPa >`
  - 位置：`点击查看地图 >`
- 点击行打开对应状态详情底部弹层；位置行直接跳系统地图
- 支持展开「原始数据」调试行（默认隐藏）

#### 6）悬浮底部导航
参考图底部悬浮胶囊：

- 3 个 Tab：`车辆`、`控车`、`我的`
- 图标 + 文字上下排列
- 选中项浅蓝胶囊背景 + 蓝色描边，未选中灰色
- 底部 16dp 悬浮，不贴死屏幕底边
- 页面内容底部留 100dp padding，避免被导航遮挡

### 5.3 控车页 ControlScreen（保持同一视觉语言）

- 顶部大标题：`控车.`（黑色特粗 30–34sp）
- 小问候副标题：`选择指令，车辆会立即响应。`（灰色）
- 车辆简卡：车型 + 车牌 + 在线状态胶囊
- PIN 状态卡：
  - 未输入：蓝色胶囊按钮 `输入控车码`
  - 已输入：绿色圆点 `控车码已就绪（本次运行有效）` + `重新输入`
- 控车分组卡片（白色大圆角，每组一个卡片）：
  - 门锁：解锁 / 闭锁
  - 后备箱：打开 / 关闭
  - 车窗 / 天窗：打开 / 留缝 / 关闭 / 起翘
  - 寻车：鸣笛 / 闪灯 / 闪灯+鸣笛
  - 发动机：启动 / 熄火
- 按钮样式：
  - 普通指令：浅蓝灰胶囊按钮 + 深色文字 + 图标
  - 主要动作：蓝色渐变胶囊按钮
  - 危险动作（熄火）：浅红底 + 深红文字
  - 执行中：按钮内 spinner，全部按钮禁用
- 指令状态卡：显示 `下发中 → 执行中 → 成功/失败`，带任务进度动画
- 最近操作记录：白色列表卡片，显示时间、指令、结果
- 高级命令折叠卡片：命令下拉 + 额外参数 JSON + 发送按钮
- 底部悬浮导航保持显示

### 5.4 我的页 ProfileScreen

- 顶部大标题：`我的.`
- 账号卡片：脱敏手机号、登录状态胶囊、token 有效期提示
- 车辆摘要卡片：当前车辆、VIN、车架信息
- 功能列表卡片（参考图列表行样式）：
  - 账户安全验证（短信验证）`>`
  - 刷新车辆数据 `>`
  - 原始日志 / 调试信息 `>`
  - 退出登录（红色文字）
- 版本信息与说明

### 5.5 登录页 LoginScreen

保持参考图一致气质：

- 浅蓝紫白渐变背景 + 柔和光斑
- 左上品牌：`逸动智控.` 黑色粗体
- 大标题：`欢迎回来，车主。` 蓝色粗体
- 纯白大圆角登录卡片：
  - 手机号输入行
  - 验证码输入行 + 右侧胶囊「获取验证码」倒计时
  - 全宽蓝色渐变胶囊按钮「进入控车」
- 底部小字：仅用于个人车辆远程控制
- 登录成功平滑过渡进入首页

### 5.6 关键弹层与组件

#### PIN 安全键盘底部弹层 PinKeypadSheet

- 白色底部弹层，顶部圆角 32dp，背景轻微模糊
- 标题：`请输入控车码`
- 6 个圆点 / 方格指示
- 自定义数字键盘：大按键、圆角、浅灰底、按压反馈
- 底部蓝色渐变胶囊确认按钮
- 可选开关：`本次运行内记住`（仅内存，不落盘）
- 错误抖动 + 自动清空

#### 账户安全验证弹层 SecuritySheet

- 1004 时自动弹出
- 标题：`账户安全验证`
- 说明：需要短信验证码确认本次操作
- 验证码输入 + 发送按钮 + 60 秒倒计时
- 胶囊按钮 `提交验证`
- 成功后提示 `验证通过，请重新点击控车`

#### 车辆切换底部弹层 CarSwitchSheet

- 白色圆角底部弹层
- 车辆列表项：车名、配置、车牌、VIN 脱敏、在线状态
- 当前车辆蓝色选中标记

#### 地图跳转

- 点击位置行：使用系统 Intent 打开高德地图 / 网页地图
- 不申请定位权限

### 5.7 动效与细节

- 页面切换：淡入 + 轻微上移
- 卡片进入：依次淡入上浮 12dp
- 底部导航：选中胶囊 spring 动画
- 按钮点击：缩放 0.97 + 轻震动
- 刷新：旋转图标 / 骨架屏
- 状态变化：数字平滑过渡，成功状态绿点轻微呼吸
- 阴影和边框克制，不出现厚重黑边或廉价霓虹

---

## 6. 接口与数据设计

### 6.1 通用配置

```text
Base URL: https://m.iov.changan.com.cn
通用 Header: vcs-app-id: inCall
```

大部分 GET / POST 参数走 Query String。

### 6.2 登录接口

#### 发送验证码

```http
POST /app2/api/user/login/code?mobile=<手机号>
```

#### 验证码登录

```http
POST /app2/api/oauth2login/token/stageOne?mobile=<手机号>&vercode=<验证码>
```

成功响应关键字段：

```json
{
  "code": 0,
  "data": {
    "access_token": "...",
    "refresh_token": "...",
    "expires_in": 3600,
    "result_code": "0"
  },
  "success": true
}
```

注意：

- 不传 `isNev`
- 必须使用最新验证码
- token 有效期约 1 小时
- `refresh_token` 可尝试用于刷新，具体在 Phase 4 实测

### 6.3 车辆接口

#### 车辆列表

```http
POST /app2/api/v2/user/cars-by-brand-code?brandCode=CHANGAN&token=<access_token>
Content-Type: application/json

{"type":0}
```

车辆字段：

```text
carId / carName / confName / seriesName / vin / plateNumber
deviceStatus / isNev / pin / ...
```

#### 实时车况

```http
POST /app2/api/car/data?carId=<carId>&keys=*&token=<access_token>
```

关键字段映射：

- 车门：`leftFrontDoor` / `rightFrontDoor` / `leftRearDoor` / `rightRearDoor`
- 门锁：`driverDoorLock` / `passengerDoorLock` / `leftRearDoorLock` / `rightRearDoorLock`
- 车窗：`leftFrontDoorrWindow` / `rightFrontDoorrWindow` / `leftRearDoorrWindow` / `rightRearDoorrWindow`
- 后备箱 / 引擎盖 / 天窗：`trunk` / `hood` / `sunroof`
- 发动机：`engineStatus` / `engineWaterTemp`
- 空调：`air`、`airConditioningSetTemperature`
- 油量 / 续航：`fuelLeftover` / `remainedOilMile`
- 胎压：`lfTyrePressure` / `rfTyrePressure` / `lrTyrePressure` / `rrTyrePressure`
- 电压：`batteryVoltage`
- 里程：`totalOdometer`
- 温度：`environmentalTemp` / `vehicleTemperature`
- 位置：`lat` / `lng` / `gpsTime`

### 6.4 控车接口

#### 第 1 步：获取 PIN 校验码

```http
POST /app2/api/control/createPinVerifyCode?token=<access_token>
```

返回：

```json
{"code":0,"data":"213602...::...","success":true}
```

#### 第 2 步：获取控车 PIN 公钥

```http
GET /app2/api/security/key?token=<access_token>
```

**关键注意点：**

- 只传 `token`
- 绝对不能带 `mobile`、`carId`
- 带 `mobile` 会拿到另一把公钥，服务端返回「密钥已过期」

返回的 `data` 是 Base64 DER 格式 RSA 公钥，客户端需要：

```text
RSA / ECB / PKCS1Padding
```

将 6 位明文 PIN 加密后 Base64 编码。

#### 第 3 步：下发控制

```http
POST /app2/api/control/execute
  ?carId=<carId>
  &cmd=<命令>
  &pin=<RSA加密后的Base64>
  &pinVerifyCode=<createPinVerifyCode返回的data>
  &phoneType=a
  &phoneId=b
  &token=<access_token>
```

可选指令参数直接追加 Query 或参数 Map，例如：

```text
OpenAir: temperature=24&airModel=1&windPower=1
```

#### 第 4 步：轮询执行结果

```http
POST /api/car/getControlInfoByTaskId
  ?id=<requestId 或 taskId>
  &taskId=<taskId>
  &token=<access_token>
```

轮询策略：

- 间隔：2 秒
- 超时：120 秒
- `handleStatus`：
  - `Runing` / `Initialized`：继续轮询
  - `Completed`：成功
  - `Timeout` / `RunFailure`：失败
- 成功后延迟 1 秒自动刷新车况

#### 错误码约定

| code | 含义 | 处理 |
|---|---|---|
| 0 | 成功 | 进入轮询 |
| 21 | 控车码错误 | 提示并清空 PIN |
| 1004 | 账户安全校验 | 弹出短信验证流程 |
| 5 | 未设置控车码 | 提示前往官方 App 设置 |
| 3 | PIN 过期 / 需重新输入 | 提示重新输入 |
| 2 / 401 | token 过期 | 尝试刷新或回登录页 |
| 其他 | 服务端错误 | 显示 msg，可重试 |

### 6.5 账户安全验证（1004）

#### 发送安全短信

```http
POST /app2/api/code/cac/sms?usage=updatePhone&token=<access_token>
```

#### 提交短信验证码

```http
POST /app2/api/control/auth?authCode=<6位验证码>&carId=<carId>&token=<access_token>
```

验证通过后提示用户重新点击控车按钮。

---

## 7. 核心状态模型

每个流程使用明确的 UI State，避免状态混乱。

### 7.1 登录状态

```kotlin
sealed interface LoginUiState {
    data object Idle : LoginUiState
    data object SendingCode : LoginUiState
    data object CodeSent : LoginUiState
    data object LoggingIn : LoginUiState
    data class Error(val message: String) : LoginUiState
    data object Success : LoginUiState
}
```

### 7.2 车辆与车况状态

```kotlin
data class HomeUiState(
    val loadingCars: Boolean = false,
    val cars: List<CarInfo> = emptyList(),
    val selectedCar: CarInfo? = null,
    val status: CarStatus? = null,
    val loadingStatus: Boolean = false,
    val error: String? = null
)
```

### 7.3 控车状态

```kotlin
sealed interface ControlState {
    data object Idle : ControlState
    data class Sending(val label: String) : ControlState
    data class Running(val label: String, val taskId: String) : ControlState
    data class Success(val label: String, val message: String) : ControlState
    data class Failed(val label: String, val message: String) : ControlState
    data class NeedPin(val label: String) : ControlState
    data class NeedSecurityVerify(val message: String) : ControlState
}
```

---

## 8. 安全与隐私设计

1. `access_token` / `refresh_token` 使用 Android Keystore + 加密存储，不直接明文存 SharedPreferences
2. 日志、崩溃信息、界面文本中一律对 token 脱敏
3. PIN 默认只保存在内存中，退出页面或杀进程清空
4. 不保存控车码明文到磁盘
5. 仅使用 HTTPS，禁止明文流量
6. 不申请通讯录、定位、存储等无关权限
7. 定位跳转仅打开系统地图，不主动采集用户位置
8. 退出登录时清空 token、车辆缓存、PIN、日志

---

## 9. 开发阶段计划

### Phase 0：工程脚手架

目标：可安装空壳 App

交付：

- Gradle 工程
- Compose 主题（配色、字体、圆角）
- 底部导航 3 Tab 空页面
- 登录页静态界面
- 应用图标 / 启动页
- 基础网络层骨架

验收：模拟器 / 真机可安装启动，无崩溃，视觉风格确定

### Phase 1：登录闭环

目标：短信登录可用

交付：

- 发送验证码接口
- stageOne 登录接口
- 60 秒倒计时
- token 加密存储
- 登录态判断、自动进入主页
- 错误提示

验收：真实手机号登录成功，重启 App 仍保持登录

### Phase 2：车辆与车况

目标：主页完整可看

交付：

- 获取车辆列表
- 多车切换（如有）
- 车辆 Hero Card
- 车况数据解析与状态卡片
- 刷新、加载骨架屏、错误重试
- 位置跳转地图
- 原始 JSON 折叠面板

验收：能正确展示当前逸动 PLUS 的车型、车牌、VIN、状态数据

### Phase 3：远程控制核心

目标：控车全链路可用

交付：

- 自定义 PIN 安全键盘
- RSA PIN 加密
- createPinVerifyCode
- `/app2/api/control/execute`
- 指令下发 + 2 秒轮询
- 成功自动刷新车况
- 失败错误映射
- 启动/熄火二次确认
- 操作记录
- 高级命令 + 额外参数

验收：解锁 / 闭锁 / 后备箱 / 车窗 / 鸣笛等真实可用

### Phase 4：账户安全与登录保持

目标：长期使用稳定

交付：

- 1004 账户安全校验短信流程
- `refresh_token` 自动刷新（实测后接入）
- token 过期自动回登录页
- 503 / 超时 / 网络断开统一错误处理
- 后台回前台刷新策略

验收：token 过期、1004、断网场景不卡死

### Phase 5：视觉打磨与发布

目标：达到「高级大气」的最终形态

交付：

- 全页面过渡动画
- 骨架屏 / 微交互 / 震动反馈
- 浅色主题细节打磨（对比度、阴影、层次）
- 应用图标与品牌页
- 日志与调试页脱敏
- 性能优化：启动速度、重组优化
- 打包 Release APK / AAB
- 安装与使用说明

验收：真机视觉、交互、速度达到自用成品标准

---

## 10. 测试计划

### 10.1 功能测试

- 正确手机号 / 错误手机号发送验证码
- 错误验证码 / 过期验证码
- 登录成功、退出登录、重启保持登录
- 车辆列表空 / 单车 / 多车切换
- 车况字段缺失时的降级显示
- 每个快捷控车指令
- 正确 PIN / 错误 PIN
- 1004 安全校验完整流程
- 网络断开、接口超时、服务端错误

### 10.2 安全测试

- 本地存储中不能出现明文 token
- 日志中不能出现 token / PIN 明文
- PIN 杀进程后清空
- 退出登录后旧车辆数据不可见
- 截屏保护（可选）

### 10.3 兼容性测试

- 模拟器 Android 11 / 14
- 真机分辨率 1080P / 2K
- 浅色模式（默认固定浅色，后续可选跟随系统）
- 系统字体放大不崩坏

---

## 11. 风险与应对

| 风险 | 说明 | 应对 |
|---|---|---|
| 接口变更 | 长安 App 服务端可能调整 | 接口集中封装，调试页保留原始响应 |
| token 刷新未完全实测 | `/cac/api/v3/oauth2/refresh_token` 需验证 | Phase 4 真机实测，失败回登录页 |
| PIN 错误触发账户安全 | 连续错误会 1004 | 错误后及时清空 PIN，限制连续尝试 |
| 控车太频繁触发风控 | 高频请求接口可能限制 | 指令中禁用按钮，轮询 2 秒，避免连点 |
| 品牌 / 名称风险 | 不使用官方商标和官方图标 | 使用自拟名称「逸动智控」和原创图标 |
| 真机厂商后台限制 | 部分系统杀后台 | 保持前台操作，不做后台常驻 |
| 构建依赖下载 | Gradle 依赖首次需联网 | 提前准备本地缓存 / 代理 |

---

## 12. 需要确认的事项

开发前请确认：

1. **App 名称**：暂定「逸动智控」，是否使用？
2. **包名**：暂定 `com.yourname.changanremote`，是否有偏好？
3. **最低系统**：是否接受 Android 8.0（minSdk 26）？
4. **视觉风格**：是否确认照抄参考图 HondaDash 的浅色高级布局与质感（浅蓝紫白渐变背景 + 白色大圆角卡片 + 大号粗体标题 + 蓝色渐变胶囊按钮 + 悬浮胶囊底部导航）？
5. **PIN 策略**：是否接受 PIN 只在本次运行内存保留、杀进程清空？
6. **首批功能**：是否按 V1 范围开发，先做登录 + 车况 + 常用控车？
7. **调试入口**：是否保留「原始 JSON / 日志」作为隐藏或折叠调试功能？

确认后从 **Phase 0 工程脚手架** 开始动手。

---

## 13. 下一步

建议下一步直接开始：

```text
Phase 0：创建 Android 工程 + 复刻参考图浅色高级主题 + 首页 / 登录页静态 UI + 悬浮底部导航
```

完成后先给你看界面截图 / 安装包，再进入 Phase 1 登录接口开发。
