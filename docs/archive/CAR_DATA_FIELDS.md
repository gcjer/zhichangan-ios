# 车况接口原始字段整理（/app2/api/car/data）

数据来源：`POST /app2/api/car/data?carId=53082656-2511-40ab-9d05-c952d888f417&keys=*&isNev=0&token=...`

原始样本：`/tmp/cardata_latest_merge.json`（123 个字段，结合 2026-12-25 10:26 最新查询覆盖关键值）


## 字段明细

### 车辆与身份

| 字段 | 当前值/示例 | 说明 |
|---|---|---|
| `carId` | 53082656-2511-40ab-9d05-c952d888f417 | 车辆唯一 ID |
| `vin` | LS5A2DKR8NA036566 | 车架号 |
| `carConfCode` | SC7145KDB6.CNH2002 | 车型配置码 |
| `seriesCode` | C211MCA-rr | 车系编码 |
| `tuid` | 40001001220718110000023147830088 | 车联网终端/车辆唯一标识 |
| `userId` | bdcff153-8d79-41ab-97ee-e492cfee1685 | 用户 ID |
| `tenantId` | CA_PV_TENANT | 租户标识 |
| `protocolVer` | 200 | 协议版本 |
| `deviceType` | thu | 设备类型 |
| `carMode` | 3 | 车辆模式 |
| `containerName` | carbond-tu-api-5cbf6f4f7-r95sj | 服务容器名（接口内部字段） |

### 续航、油耗与里程

| 字段 | 当前值/示例 | 说明 |
|---|---|---|
| `remainingFuel` | 50 | 剩余油量百分比（App 首页使用，50 = 50%） |
| `fuelLeftover` | 20.0 | 剩余油量数值（升） |
| `remainedOilMile` | 317 | 续航里程 km |
| `fuelConsumption100km` | 7.9 | 百公里油耗 L/100km |
| `totalOdometer` | 54342.5 | 总里程 km |
| `igniteCumulativeMileage` | 7.9 | 点火后累计里程 |
| `igniteCumulativeOil` | 7.9 | 点火后累计油耗 |

### 车门、车窗、锁、尾门、天窗

| 字段 | 当前值/示例 | 说明 |
|---|---|---|
| `driverDoorLock` | 0 | 主驾门锁 |
| `passengerDoorLock` | 0 | 副驾门锁 |
| `leftRearDoorLock` | 0 | 左后门锁 |
| `rightRearDoorLock` | 0 | 右后门锁 |
| `driverDoor` | 0 | 主驾门 |
| `passengerDoor` | 0 | 副驾门 |
| `leftFrontDoor` | 0 | 左前门 |
| `leftFrontDoorStatus` | 0 | 左前门状态 |
| `leftRearDoor` | 0 | 左后门 |
| `leftRearDoorStatus` | 0 | 左后门状态 |
| `rightRearDoor` | 0 | 右后门 |
| `rightRearDoorStatus` | 0 | 右后门状态 |
| `rightFrontDoor` | 0 | 右前门状态（注意拼写 right） |
| `leftFrontDoorrWindow` | 0 | 左前车窗（注意接口拼写 Doorr） |
| `rightFrontDoorrWindow` | 0 | 右前车窗（Doorr） |
| `leftRearDoorrWindow` | 0 | 左后车窗（Doorr） |
| `rightRearDoorrWindow` | — | 右后车窗（Doorr） |
| `leftRearWindow` | 0 | 左后车窗 |
| `rightRearWindow` | 0 | 右后车窗 |
| `driverWindow` | — | 主驾车窗 |
| `diverWindow` | 0 | 主驾车窗（接口拼写缺少 r） |
| `passengerWindow` | 0 | 副驾车窗 |
| `window` | 0 | 车窗汇总/状态位 |
| `door` | 0 | 车门汇总/状态位 |
| `hood` | 0 | 引擎盖 |
| `trunk` | 0 | 后备箱 |
| `sunroof` | 0 | 天窗 |

### 发动机、底盘与安全系统

| 字段 | 当前值/示例 | 说明 |
|---|---|---|
| `engineStatus` | 0 | 发动机状态（0 熄火） |
| `engineSpeed` | 65535 | 发动机转速（65535=无效值） |
| `engineStartHibit` | 0 | 启动限制/禁止标志 |
| `engineSystemStatus` | 0 | 发动机系统状态 |
| `engineCoolantStatus` | 0 | 冷却液状态 |
| `transmissionSystemStatus` | 0 | 变速箱状态 |
| `absStatus` | 0 | ABS 状态 |
| `airbagSystemStatus` | 0 | 安全气囊系统状态 |
| `assistantSteeringStatus` | 0 | 转向辅助状态 |
| `vehicleStabilityControlSystemStatus` | 0 | 车身稳定系统状态 |
| `powerStatusFeedBack` | 0 | 电源状态反馈 |
| `lowOilPressureFlag` | 0 | 低机油压力报警 |
| `fireStatus` | 2 | 点火/熄火状态位（2=熄火） |

### 灯光与信号

| 字段 | 当前值/示例 | 说明 |
|---|---|---|
| `light` | 0 | 灯光状态 |
| `positionLight` | 0 | 位置灯 |
| `positionLamp` | 0 | 位置灯（同义字段） |
| `lowBeam` | 0 | 近光灯 |
| `highBeam` | 0 | 远光灯 |
| `frontFogLight` | 0 | 前雾灯 |
| `rearFogLight` | 0 | 后雾灯 |
| `frontFoglamp` | 0 | 前雾灯（同义字段） |
| `rearFoglamp` | 0 | 后雾灯（同义字段） |
| `leftTurnSignal` | 0 | 左转向灯 |
| `rightTurnSignal` | 0 | 右转向灯 |
| `turnLndicator` | 0 | 转向灯汇总 |
| `turnLndicatorLeft` | 0 | 左转向灯（同义） |
| `turnLndicatorRight` | 0 | 右转向灯（同义） |

### 胎压

| 字段 | 当前值/示例 | 说明 |
|---|---|---|
| `lfTyrePressure` | 223 | 左前胎压，单位 0.01 bar（223 = 2.23 bar） |
| `rfTyrePressure` | 219 | 右前胎压（219 = 2.19 bar） |
| `lrTyrePressure` | 230 | 左后胎压（230 = 2.30 bar） |
| `rrTyrePressure` | 230 | 右后胎压（230 = 2.30 bar） |
| `lfPressureWarning` | 0 | 左前胎压报警 |
| `rfPressureWarning` | 0 | 右前胎压报警 |
| `lrPressureWarning` | 0 | 左后胎压报警 |
| `rrPressureWarning` | 0 | 右后胎压报警 |
| `fulePressureLowFlag` | 0 | 胎压过低总标志（接口拼写 fule） |

### 空调、空气与舒适

| 字段 | 当前值/示例 | 说明 |
|---|---|---|
| `air` | {"temperature": "26", "status": "0", "wind": "3"} | 空调对象：temperature 设定温度 / status 开关 / wind 风量 |
| `airStatus` | 0 | 空调状态 |
| `airConditioningSetTemperature` | 18.0 | 空调设定温度（18.0） |
| `airConditioningHairDirection` | 0 | 出风方向 |
| `airConditioningHairRatings` | 0 | 风量档位 |
| `airConditioningSetTime` | 0 | 空调定时 |
| `airRecycleStatus` | 1 | 车内循环状态 |
| `airQualityInCarLevel` | 0 | 车内空气质量等级 |
| `pm25` | 0 | PM2.5 数值 |
| `seatHeatingOrVentilation` | 1 | 座椅加热/通风 |
| `ultraVioletLightStatus` | 0 | 紫外线灯状态 |

### 温度与电压

| 字段 | 当前值/示例 | 说明 |
|---|---|---|
| `engineWaterTemp` | 92.2 | 发动机水温 ℃（92.2，正常范围） |
| `vehicleTemperature` | 28.0 | 车内温度 ℃ |
| `environmentalTemp` | 4 | 车外/环境温度 ℃ |
| `batteryVoltage` | 13.1 | 电瓶电压 V |

### 定位与 GPS

| 字段 | 当前值/示例 | 说明 |
|---|---|---|
| `lat` | 31.3516516 | 纬度（GCJ-02） |
| `lng` | 120.6777833 | 经度（GCJ-02） |
| `alti` | 7.700012 | 海拔 m |
| `heading` | 169.65 | 航向角 |
| `gpsTime` | 2026-12-15 19:29:25 | GPS 时间 |
| `isValidGps` | True | GPS 是否有效 |
| `validGps` | True | GPS 有效标志（同义字段） |
| `satNum` | 36 | 卫星数量 |
| `signaIntensity` | 26 | 信号强度 |
| `isHistoryPoi` | 0 | 是否历史位置点 |
| `networkType` | 4 | 网络类型 |

### 时间、请求与状态

| 字段 | 当前值/示例 | 说明 |
|---|---|---|
| `serverTime` | 2026-12-24 06:18:38.26 | 服务端时间 |
| `deviceTime` | 2026-12-15 19:31:25 | 设备时间 |
| `terminalTime` | 2026-12-25 10:26:42 | 车机最后上报时间 |
| `recordTime` | 2025-04-27 18:08:36.913 | 记录时间 |
| `lastUpdatedTime` | 2026-12-23 00:19:02.981 | 最后更新时间 |
| `lastLoginTime` | 2026-12-23 00:19:02 | 最后登录时间 |
| `requestId` | 20261215193125128 | 本次请求 ID |
| `status` | 2 | 车辆在线/状态位 |
| `vehicleSpeed` | 0.0 | 车速 km/h |
| `speed` | 0.0 | 车速（同义字段） |
| `keyAlarm` | 2 | 钥匙报警状态 |
| `keyLowPower` | 0 | 钥匙低电量 |
| `keylessEntryStartSystemStatus` | 0 | 无钥匙进入启动系统状态 |

### 其他/未归类字段

| 字段 | 当前值/示例 |
|---|---|
| `ignitionTime` | 2026-12-15 19:12:33 |
| `leftFrontDoorLock` | 0 |
| `rightFrontDoorLock` | 0 |
| `rightFrontDoorStatus` | 0 |
| `sidAndMid` | 5,200 |


## 已确认的关键结论

- 油量百分比取 `remainingFuel`（当前 **50**），不是 `fuelLeftover`（20.0，油量数值，不应拼 `%`）。
- 续航取 `remainedOilMile`（317 km）。
- 胎压单位是 0.01 bar：`223` 显示为 `2.23 bar`；真实值左前/右前/左后/右后 = **2.23 / 2.19 / 2.30 / 2.30**。
- 水温取 `engineWaterTemp`（92.2°C），是接口原始值，属正常工况。
- 时间字段以 `terminalTime`（车机最后上报）为准；`serverTime` 是服务端时间。
- 同一含义存在重复字段/拼写差异（`driverDoor`/`leftFrontDoor`、`driverWindow`/`diverWindow`、`leftFrontDoorrWindow`、`turnLndicator...`），取数时优先使用我们在 `CarStatus` 里已验证可靠的那一组。
- 单位与原始值：电压 V、温度 °C、里程 km、胎压 0.01 bar。
