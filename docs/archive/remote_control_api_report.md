# 长安 inCall / 智慧云控 远程控车接口逆向整理

> 目标 APK：`智慧云控.apk`
> 实际包名：`cn.com.changan.cvim`
> 版本：`5.4.1`（versionCode 129）
> 外层：LSPatch 包装壳；内层原包：`assets/lspatch/origin.apk`
> 原包保护：爱加密（ijiami），Java 代码在 `assets/ijiami.dat` / `ijiami.ajm` 中，运行时由 `assets/ijm_lib/*/libexec.so`、`libexecmain.so` 解密加载。

## 1. 结论摘要

- 正式环境域名：`https://m.iov.changan.com.cn`
- 备用/其他环境：`https://incallapi.changan.com.cn`、`https://family.iov.changan.com.cn`
- 公共请求头：`vcs-app-id: inCall`
- 公共参数：`token`、`isNev`、`deviceId`
- 登录后拿到 `token`，控车还需要车辆 `carId`、控车码 `pin`、`pinVerifyCode`。
- 控车核心接口有两个版本：
  1. **原生插件/Cordova 路径**：`POST /api/car/secretControl`（`Plugins.callFunc` 里 `carControl` 分支映射的 URL）
  2. **H5/非 Cordova 兜底路径**：`POST /app2/api/control/execute`
- 任务结果查询：
  - 普通控车：`POST /api/car/getControlInfo`，参数 `{id, carId}`
  - 360 全景/拍照：`POST /api/car/getControlInfoByTaskId`，参数 `{id, taskId, carId}`
- 车况查询：`POST /app2/api/car/data`，参数 `{carId, keys:"*"}`

> 说明：H5 层代码已完整确认；原生插件 `InterfacePlugin.carControl` 的最终 HTTP 请求体/签名细节被爱加密壳保护，目前能确认的是它接收的参数对象、与 `/api/car/secretControl` 的映射关系，以及非原生兜底路径 `/app2/api/control/execute` 的完整参数结构。后面给出真机抓包/ Hook 建议。

## 2. 认证与前置接口

| 用途 | 方法 | 路径 | 主要参数 |
|---|---|---|---|
| 账号密码登录 | POST | `/api/user/login` | `phone, password, checkCode, refreshToken` |
| 手机号登录 | POST | `/api/user/mobileLogin` | 登录参数 |
| 刷新 token | GET | `/cac/api/v1/oauth2/refresh_token` | `client_id=bce34639784c4b159e7ebeda9a5d13bb`、`refresh_token=...` |
| 续期 token | POST | `/appserver/api/user/renewalToken` | `token` |
| 用户车辆列表 | GET | `/app2/api/user/cars` | `type`（0/1）、`toast:false` 等 |
| 车辆详情 | GET | `/app2/api/v2/car/detail` | `carId` 等 |
| 车辆功能配置 | GET | `/app2/api/car/func` | `carId` 等 |
| 付费功能配置 | GET | `/app2/api/car/func-pay` | `carId` 等 |
| 获取 RSA 公钥 | GET | `/app2/api/security/key` | `toast:false` 等 |
| 获取图片验证码 | POST | `/appserver/api/sms/getImageCode` | `ErrorAutoProjectile:false` |

登录/请求拦截器会自动附加：
- `params.token`（若本地有 token）
- `params.isNev`（默认 `"0"`）
- `params.deviceId`
- header `vcs-app-id: inCall`

## 3. 控车码（PIN）与短信授权接口

| 用途 | 方法 | 路径 | 主要参数 |
|---|---|---|---|
| 发送控车短信验证码 | POST | `/app2/api/control/auth` | `authCode, carId` |
| 旧版控车授权 | POST | `/api/car/controlAuth` | 旧参数 |
| 校验控车码 | POST | `/app2/api/control/check-pin` | `carId, pin` 等 |
| 获取 PIN 校验码 | POST | `/app2/api/control/createPinVerifyCode` | `toast:false` |
| 设置控车码 | POST | `/app2/api/control/set-pin` | `carId, pin, authCode` |
| 修改控车码 | POST | `/app2/api/control/change-pin` | `carId, pin, newPin, authCode` |
| 重置控车码 | POST | `/app2/api/control/reset-pin` | `carId, ...` |
| 车辆是否已设置 PIN | POST | `/appserver/api/car/checkPin` | `carId` |
| 校验 PIN 是否正确 | POST | `/appserver/api/car/isCorrectPin` | `carId, pin` 等 |
| 找回 PIN | POST | `/appserver/api/car/findPin` | 手机号/验证码等 |
| 旧版设置 PIN | POST | `/appserver/api/car/setPin` | `carId, pin, type, password, authCode` |

### H5 侧 PIN 加密流程（非 Cordova 兜底）

1. 调 `GET /app2/api/security/key` 获取服务器 RSA 公钥字符串。
2. 前端用 `JSEncrypt` 以 `-----BEGIN PUBLIC KEY-----<key>-----END PUBLIC KEY-----` 加密控车码，得到 `pin`。
3. 调 `POST /app2/api/control/createPinVerifyCode` 获取 `pinVerifyCode`。
4. 将 `pin`、`pinVerifyCode` 一起放入控车请求参数。

Cordova 环境下，H5 不再做上述加密，而是把明文 `pin` 传给原生插件 `InterfacePlugin.carControl`，由原生层完成加密与 `pinVerifyCode` 获取。

## 4. 控车请求公共参数

H5 在调用控车（`bfClient.sendPinCodeByNavigator`）时构造的对象：

```json
{
  "carId": "车辆ID",
  "phoneType": "a",
  "phoneId": "b",
  "pin": "控车码或加密后的控车码",
  "pinVerifyCode": "PIN校验码（原生/H5加密流程获取）",
  "cmd": "命令码",
  "toast": false,
  "token": "登录token",
  "isNev": "0",
  "deviceId": "设备ID",
  "temperature": "0"
}
```

注意：
- `packaging.js` 的 `carControl` 会在 `temperature` 为空时强制补 `temperature: "0"`，所以大多数命令也会带 `temperature:"0"`。
- `phoneType` / `phoneId`：普通控车 H5 写死为 `"a"` / `"b"`；360 全景/拍照使用 `device.model` / `device.uuid`，并额外带 `notifyTuType: 2`。
- 非 Cordova 兜底会走 `POST /app2/api/control/execute`；Cordova 下走 `Plugins.callFunc({Func:"carControl"})` -> `navigator.packaging.carControl` -> 原生 `InterfacePlugin.carControl`。

## 5. 控车命令表

> 下面字段为 H5 层实际拼装的业务字段；公共字段见上一节。实际可用命令以车辆 `/app2/api/car/func` 返回为准。

| 命令码 cmd | 含义 | 额外参数 | 说明/适用性提示 |
|---|---|---|---|
| `LockDoor` | 闭锁 | 无 | 22 款逸动 PLUS 常用 |
| `UnLockDoor` | 解锁 | 无 | 常用 |
| `OpenAir` | 开启空调 | `temperature`, `airModel`, `windPower` | 默认 `temperature:"18"`, `airModel:"1"`, `windPower:"1"` |
| `CloseAir` | 关闭空调 | `temperature`, `airModel`, `windPower` | 同上 |
| `OpenClosePurifier` | 空气净化器开关 | `airPurifier` | H5 固定传 `airPurifier:0`，具体语义需看车型配置 |
| `OpenTrunk` | 开启后备箱 | 无 | 常用 |
| `CloseTrunk` | 关闭后备箱 | 无 | 常用 |
| `OpenWindow` | 打开车窗 | 无 | 常用 |
| `CloseWindow` | 关闭车窗 | 无 | 常用 |
| `WindowSlit` | 车窗留缝 | 无 | 常用 |
| `OpenDormer` | 开启天窗 | 无 | 带天窗车型 |
| `CloseDormer` | 关闭天窗 | 无 | 带天窗车型 |
| `SkyWindowLiftUp` | 天窗起翘 | 无 | 带天窗车型 |
| `OpenEngine` | 远程启动发动机 | 无 | 部分配置/TBOX 支持 |
| `CloseEngine` | 远程熄火 | 无 | 部分配置/TBOX 支持 |
| `Whistle` | 鸣笛 | 无 | 寻车 |
| `RemoteSearchCar` | 闪灯+鸣笛 | 无 | 寻车 |
| `FlashLight` | 闪灯 | 无 | 寻车 |
| `SeatHeating` | 座椅加热 | `lfSeatStatus`, `rfSeatStatus` | 0=关，1..档位；档位由车型配置决定（默认 2 或 3 档） |
| `SeatVentilation` | 座椅通风 | `lfSeatStatus`, `rfSeatStatus` | 0=关，1..档位；部分车型支持 |
| `SteeringWheelHeating` | 方向盘加热 | `steeringWheelHeating` | H5 传 0/1，部分车型支持 |
| `OpenFragrance` | 开启香氛 | `fragranceRunTime:"5"`, `fragranceAway`, `fragranceConcentration`, `type:"OpenFragrance"` | `fragranceAway` 香盒号 1/2/3，`fragranceConcentration` 1/2/3；部分车型支持 |
| `CloseFragrance` | 关闭香氛 | `fragranceRunTime:"5"`, `fragranceAway:"1"`, `fragranceConcentration:"3"`, `type:"CloseFragrance"` | 部分车型支持 |
| `openUltraVioletLight` | 开启紫外线杀菌 | 无 | 部分车型支持 |
| `closeUltraVioletLight` | 关闭紫外线杀菌 | 无 | 部分车型支持 |
| `unlockChargingGun` | 解锁充电枪 | 无 | 新能源车型 |
| `UpCarCondition` | 刷新/查询车况 | 无 | 常用 |
| `ControlSavingMode` | 开启省电模式 | 无 | 部分车型支持 |
| `ReserveCycleOpenAir` | 预约空调 | `airTemperature`, `timeHour`, `weeks`, `taskId`（编辑时） | `weeks` 为逗号分隔的 1..7 |
| `CancelReserveCycleOpenAir` | 取消预约空调 | `taskId` | 与预约空调配对 |
| `ReserveCharge` | 预约充电 | `timeHour`, `weeks`, `chargeSoc`, `type:"charge"`, `taskId`（编辑时） | 新能源车型 |
| `ReservationBatteryHeating` | 电池预热 | `timeHour`, `taskId`（编辑时） | 新能源车型 |
| `CancelReserve` | 取消预约 | `cancelReserveType`, `taskId` | `cancelReserveType:"18"` 取消预约充电，`"39"` 取消电池预热 |
| `ClosePowerBatteryBreak` | 关闭电池保温 | 无 | 新能源车型 |
| `musicLightShow` | 音乐灯光秀 | `openOrClose` | `1` 开，`0` 关；部分车型支持 |
| `photograph` | 车外 360 拍照 | 无（原生会补 `notifyTuType:2`） | 360 全景车型 |
| `takePhoto` | 车内拍照 | `photoLocation:1` | 车内摄像头车型 |
| `WifiParam` | 刷新车机 Wi-Fi 参数 | `noNeedCloud:true` | 部分车型/TBOX 支持 |
| `remoteMonitoring` | 远程监控 | 无 | 入口命令，实际视频流接口需另行确认 |

### 旧版/其他接口里出现过的控车路径

- `POST /api/car/control`：旧版控车接口，在当前 `zhixing` 主包里仍能看到旧代码定义，但新逻辑优先走 `/app2/api/control/execute` 或原生插件 `/api/car/secretControl`。
- `POST /api/car/wakeupTu`：唤醒 TBOX（`awakenTbox`）。
- `POST /api/car/getRemainWakeupTimes`：查询剩余唤醒次数（`getRemainWakeupTime`）。
- `POST /appserver/api/car/getControlActionHistory`：查询控车历史，参数 `{carId, pageSize:20, page, startTime, endTime}`。
- `POST /appserver/api/car/getCarByCarId`：按 carId 查车辆信息。
- `GET /app2/api/car/location`：车辆位置。
- `POST /appserver/api/cardata/getCarLocation`：车辆位置（旧）。
- `POST /app2/api/v2/control/preset`：车辆预设置。
- `GET /app2/api/v2/control/wifi-setting`：读取加密后的 Wi-Fi 设置。
- `POST /appserver/api/device/getTerminalWifiSetting`：读取终端 Wi-Fi 设置。

## 6. 任务结果查询与状态

### 普通控车轮询
```http
POST /api/car/getControlInfo
Content-Type: application/x-www-form-urlencoded

id=<requestId 或 taskId>&carId=<carId>&token=<token>
```
返回关键字段：
- `handleStatus`: `Initialized` / `Runing` / `Completed` / 其他失败状态
- `handleStatusDesc`
- `cmdFinishTime`
- `resultDesc`

### 360 全景/拍照轮询
```http
POST /api/car/getControlInfoByTaskId
Content-Type: application/x-www-form-urlencoded

id=<requestId>&taskId=<taskId>&carId=<carId>&token=<token>
```

### 车况查询
```http
POST /app2/api/car/data
Content-Type: application/x-www-form-urlencoded

carId=<carId>&keys=*&token=<token>&isNev=0&deviceId=<deviceId>
```
返回 `code=0` 且 `data` 为车况对象（车门、车窗、天窗、后备箱、车锁、空调、座椅、紫外线、电量等状态）。

## 7. 任务/预约状态接口

| 用途 | 方法 | 路径 | 参数 |
|---|---|---|---|
| 预约空调任务列表 | GET | `/app2/api/control/air-tasks` | `carId` |
| 预约充电任务列表 | GET | `/app2/api/control/charge-tasks` | `carId` |
| 电池预热任务列表 | GET | `/app2/api/control/battery-heating-tasks` | `carId` |
| 紫外线杀菌状态 | GET | `/app2/api/control/ultraVioletStatus` | `carId` |
| 车辆预设置项 | POST | `/appserver/api/cardata/getAllCarPreSettingOptions` | `carId` |

## 8. 22 款逸动 PLUS 尊贵版适配建议

APK 内的本地 `car_function_config.xml` 有 `control/remoteBaseControl`（通用新车型控制）和 `control/remoteControl1-c211`（C211 车况配置）。实际某台车支持哪些命令，以服务器接口返回为准：

```http
GET /app2/api/car/func?carId=<carId>&token=<token>
GET /app2/api/car/func-pay?carId=<carId>&token=<token>
```

对 22 款逸动 PLUS 尊贵版（燃油车），通常重点验证：
- 车锁：`LockDoor` / `UnLockDoor`
- 空调：`OpenAir` / `CloseAir`（`temperature`, `airModel`, `windPower`）
- 后备箱：`OpenTrunk` / `CloseTrunk`
- 车窗：`OpenWindow` / `CloseWindow` / `WindowSlit`
- 天窗：`OpenDormer` / `CloseDormer` / `SkyWindowLiftUp`（带天窗配置）
- 寻车：`Whistle` / `RemoteSearchCar` / `FlashLight`
- 车况：`UpCarCondition`
- 预约空调：`ReserveCycleOpenAir` / `CancelReserveCycleOpenAir`
- 发动机远程启停：`OpenEngine` / `CloseEngine`（看配置/TBOX）
- 省电模式：`ControlSavingMode`（看配置）

通常不适用（新能源/高配车型功能）：
- `ReserveCharge`、`ReservationBatteryHeating`、`CancelReserve`（18/39）、`ClosePowerBatteryBreak`、`unlockChargingGun`
- `OpenFragrance` / `CloseFragrance`、`SeatVentilation`、`SteeringWheelHeating`、`openUltraVioletLight` / `closeUltraVioletLight`、`musicLightShow`、`OpenClosePurifier`（需以 `/app2/api/car/func` 为准）

## 9. 尚未完全确认的点（原生插件层）

1. 原生 `InterfacePlugin.carControl` 最终请求的是 `/api/car/secretControl` 还是 `/app2/api/control/execute`。
   - 从 `Plugins.callFunc` 的 switch 分支看，`Func:"carControl"` 对应 `url = baseUrl + "/api/car/secretControl"`。
   - 但原生 `navigator.packaging.carControl` 只接收 `param`，不接收 URL，说明 URL 是原生插件内部写死的；大概率就是 `/api/car/secretControl`。
2. 原生层 PIN 加密方式：大概率与 H5 一致（RSA 公钥来自 `/app2/api/security/key` + `pinVerifyCode` 来自 `/app2/api/control/createPinVerifyCode`），但具体参数名、是否有额外签名/时间戳/nonce、请求头，需要真机抓包或 Hook 确认。
3. 原生层是否额外带 `phoneType`/`phoneId`/`notifyTuType` 等字段，H5 在 Cordova 分支传的是 `phoneType:"a", phoneId:"b"`；360 拍照分支传 `device.model/device.uuid + notifyTuType:2`。

### 建议下一步（开发前必做）
- 在真机（Root）上用 Frida Hook `okhttp3.Request` / `java.net.HttpURLConnection` / `InterfacePlugin.carControl`，抓一次实际控车请求，确认最终 URL、完整参数、签名、Header。
- 或使用 mitmproxy + 绕过 SSL Pinning 抓包。
- 先调用 `/app2/api/car/func` 拉取目标车辆功能列表，再按返回的命令集做 UI 和调用白名单，避免调用车型不支持的命令。

---

# 补充：引力域 APK（com.changan.uni 3.3.0）逆向结果

## 1. 安装包与保护
- 下载页：`https://img.uni.changan.com.cn/download/index.html?channel=10206`
- 最新版本接口：`POST https://api.uni.changan.com.cn/base/app/getLastestAppVersion2`，body `{"type":0}`
- 安装包：`uni-release-rh-202612021850-arm64-v8a-1.3.3.0.2299_uni_signed.apk`
- 包名：`com.changan.uni`，版本 `3.3.0`（versionCode 321）
- 仍为爱加密加固（`assets/ijiami.dat` / `assets/ijiami.ajm`，`s.h.e.l.l.S`）

## 2. 新控车接口（V2，ostsp）
在 `assets/DevApp/static/js/app.eabe3415.js` 等 H5 中找到：

```http
POST https://ostsp.changan.com.cn/openService/oscarcontrol/car/api/V2/carControl
Content-Type: application/json
```

请求体结构（来自 H5 的 OpenEngine / CloseEngine / 预约控制）：

```json
{
  "carId": "车辆ID",
  "phoneType": "a",
  "phoneId": "b",
  "pin": "控车码",
  "cmd": "LockDoor",
  "isNev": 2,
  "token": "登录token",
  "mapType": "GCJ02",
  "mapArgsJson": {}
}
```

预约/设置类命令会额外带：

```json
{
  "senderType": "app"
}
```

例如：
```json
{
  "carId": "车辆ID",
  "cmd": "ReserveCharge",
  "senderType": "app",
  "mapArgsJson": {
    "timeHour": "00:00",
    "weeks": "1,2,3,4,5",
    "chargeSoc": 90
  }
}
```

## 3. V2 任务结果查询

```http
GET https://ostsp.changan.com.cn/openService/oscarcontrol/car/api/V2/getTaskIdResult?taskId=<taskId>
```

H5 逻辑：
- `carControl` 成功返回 `{code:0,data:{taskId}}`
- 每秒轮询 `getTaskIdResult`，直到 `cmdStatus` 为 `completed`；`running` / `initialized` 继续轮询；超时 300 秒。

## 4. V2 请求头签名（cc2 域名 ostsp）

H5 的 `y()` 封装会给 ostsp 请求加签名 Header：

```json
{
  "timestamp": "毫秒时间戳",
  "nonce": "6位随机字符串",
  "appid": "0a7058f2fcd72ee8f98c7847085b6307",
  "clientId": "VIN（没有则 123456）",
  "sign": "SHA256 大写",
  "content-type": "application/json"
}
```

签名原文（模块 6281）：

```text
appId=<APP_ID>&clientId=<clientId>&nonce=<nonce>&timestamp=<timestamp>&<按key排序的参数串>appSecret=<APP_SECRET>
```

其中：
- `APP_ID = 0a7058f2fcd72ee8f98c7847085b6307`
- `APP_SECRET = AFB17D724B5EC7CDC2142D2F012B9B44`
- 参数串：对请求 data 的 key 按字母排序，嵌套对象也按 key 排序后 `JSON.stringify`；格式 `key=value&`
- `sign = SHA256(原文).toUpperCase()`

## 5. 引力域 H5 里确认到的命令/配置

`assets/control_config.json` 包含：
- `UnLockDoor` / `LockDoor`
- `OpenEngine` / `CloseEngine`
- `OpenWindow` / `CloseWindow` / `WindowSlit`
- `OpenDormer` / `CloseDormer` / `SkyWindowLiftUp`
- `OpenFragrance` / `CloseFragrance`
- `unlockChargingGun`
- `SteeringWheelHeating`（`otherParams: {steeringWheelHeating:0/1}`）
- `OpenTrunk` / `CloseTrunk`
- `openUltraVioletLight` / `closeUltraVioletLight`
- `musicLightShow`（`otherParams: {openOrClose:1}`）
- `SeatHeating`
- `remoteSetCmd`（`mapArgsJson` 里带 `acChargeVal` / `acLockStatus` / `openChargeStatus` / `lowPowerStatus` / `acChargeStatus`）
- `ReserveCharge` / `CancelReserve` / `ReservationBatteryHeating`
- 遥控泊车 / 远控泊车入口（`castingItem` / `remoteVideoControl`）

## 6. 登录现状
- 旧接口 `POST https://m.iov.changan.com.cn/api/user/login` 实测返回：

```json
{"code":11,"data":null,"msg":"该功能已下线，请使用长安汽车APP","success":false}
```

- 引力域 H5 的登录页仍然调用 `/api/user/login`，但该接口已经被下线。
- 引力域主 App 的登录大概率在原生层（且被爱加密保护），H5 没有暴露新的登录路径。
- 建议：从已登录的引力域 App 获取有效 token（真机抓包 / Frida Hook），或继续逆向原生登录接口。

## 7. 已验证的 V2 接口存活
无鉴权直接请求：

```http
POST https://ostsp.changan.com.cn/openService/oscarcontrol/car/api/V2/carControl
```

返回：

```json
{"code":40000,"msg":"未知租户车辆，暂不提供访问","data":null}
```

说明接口在线，但需要真实车辆、token 和签名 Header。
