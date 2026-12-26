import Foundation

struct CarCommand: Identifiable {
    let cmd: String
    let label: String
    let group: String
    let extras: [String: String]
    let note: String

    var id: String { cmd + "|" + label }

    init(_ cmd: String, _ label: String, _ group: String, extras: [String: String] = [:], note: String = "") {
        self.cmd = cmd
        self.label = label
        self.group = group
        self.extras = extras
        self.note = note
    }
}

struct CommandGroup: Identifiable {
    let id: String
    let commands: [CarCommand]
}

enum CommandCatalog {
    static let quick: [CarCommand] = [
        CarCommand("UnLockDoor", "解锁", "车门"),
        CarCommand("LockDoor", "锁车", "车门"),
        CarCommand("OpenWindow", "开窗", "车窗"),
        CarCommand("CloseWindow", "关窗", "车窗"),
        CarCommand("WindowSlit", "留缝", "车窗"),
        CarCommand("SkyWindowLiftUp", "天窗翘起", "天窗"),
        CarCommand("OpenDormer", "天窗全开", "天窗"),
        CarCommand("CloseDormer", "关天窗", "天窗"),
        CarCommand("RemoteSearchCar", "寻车", "灯光 / 寻车"),
        CarCommand("OpenEngine", "启动", "发动机"),
        CarCommand("CloseEngine", "熄火", "发动机"),
        CarCommand("FlashLight", "闪灯", "灯光 / 寻车")
    ]

    static let all: [CarCommand] = [
        CarCommand("UnLockDoor", "解锁", "车门"),
        CarCommand("LockDoor", "锁车", "车门"),
        CarCommand("OpenTrunk", "开后备箱", "车门"),
        CarCommand("CloseTrunk", "关后备箱", "车门"),
        CarCommand("LockCar", "锁车（别名）", "车门"),
        CarCommand("UnlockCar", "解锁（别名）", "车门"),

        CarCommand("OpenWindow", "打开车窗", "车窗"),
        CarCommand("CloseWindow", "关闭车窗", "车窗"),
        CarCommand("WindowSlit", "车窗留缝", "车窗"),

        CarCommand("SkyWindowLiftUp", "天窗翘起", "天窗"),
        CarCommand("OpenDormer", "天窗全开", "天窗"),
        CarCommand("CloseDormer", "关闭天窗", "天窗"),

        CarCommand("OpenEngine", "启动发动机", "发动机"),
        CarCommand("CloseEngine", "关闭发动机", "发动机"),

        CarCommand("OpenAir", "开启空调", "空调", extras: ["temperature": "24", "windPower": "3", "airModel": "0"]),
        CarCommand("CloseAir", "关闭空调", "空调"),
        CarCommand("openAir", "开启空调（开放通道）", "空调", extras: ["temperature": "24"]),
        CarCommand("closeAir", "关闭空调（开放通道）", "空调"),
        CarCommand("ReserveCycleOpenAir", "预约空调", "空调"),
        CarCommand("CancelReserveCycleOpenAir", "取消预约空调", "空调"),
        CarCommand("OpenClosePurifier", "净化器开关", "空调", extras: ["airPurifier": "1"]),

        CarCommand("RemoteSearchCar", "寻车", "灯光 / 寻车"),
        CarCommand("FindCar", "寻车（别名）", "灯光 / 寻车"),
        CarCommand("FlashLight", "闪灯", "灯光 / 寻车"),
        CarCommand("Whistle", "鸣笛", "灯光 / 寻车"),
        CarCommand("openLightShow", "开启音乐灯光秀", "灯光 / 寻车"),
        CarCommand("closeLightShow", "关闭音乐灯光秀", "灯光 / 寻车"),
        CarCommand("musicLightShow", "音乐灯光秀", "灯光 / 寻车"),

        CarCommand("photograph", "车外拍照", "拍照 / 查询"),
        CarCommand("takePhoto", "拍照（别名）", "拍照 / 查询"),
        CarCommand("UpCarCondition", "查询车况", "拍照 / 查询"),

        CarCommand("SeatHeating", "座椅加热", "舒适配置", extras: ["lfSeatStatus": "1", "rfSeatStatus": "1"]),
        CarCommand("SeatVentilation", "座椅通风", "舒适配置", extras: ["lfSeatStatus": "1", "rfSeatStatus": "1"]),
        CarCommand("SteeringWheelHeating", "方向盘加热", "舒适配置"),
        CarCommand("OpenFragrance", "开启香氛", "舒适配置"),
        CarCommand("CloseFragrance", "关闭香氛", "舒适配置"),
        CarCommand("openUltraVioletLight", "开启紫外线杀菌", "舒适配置"),
        CarCommand("closeUltraVioletLight", "关闭紫外线杀菌", "舒适配置"),

        CarCommand("ReserveCharge", "预约充电", "新能源"),
        CarCommand("CancelReserve", "取消预约充电", "新能源"),
        CarCommand("ReservationBatteryHeating", "电池预热", "新能源"),
        CarCommand("unlockChargingGun", "解锁充电枪", "新能源"),
        CarCommand("ClosePowerBatteryBreak", "关闭电池保温", "新能源"),
        CarCommand("ControlSavingMode", "省电模式", "新能源")
    ]

    static let groups: [CommandGroup] = {
        var order: [String] = []
        var dict: [String: [CarCommand]] = [:]
        for command in all {
            if dict[command.group] == nil {
                order.append(command.group)
                dict[command.group] = []
            }
            if !(dict[command.group]?.contains(where: { $0.cmd == command.cmd }) ?? false) {
                dict[command.group]?.append(command)
            }
        }
        return order.compactMap { name in
            guard let commands = dict[name], !commands.isEmpty else { return nil }
            return CommandGroup(id: name, commands: commands)
        }
    }()

    static func label(_ cmd: String) -> String {
        if let c = all.first(where: { $0.cmd.caseInsensitiveCompare(cmd) == .orderedSame }) { return c.label }
        if let c = quick.first(where: { $0.cmd.caseInsensitiveCompare(cmd) == .orderedSame }) { return c.label }
        return cmd
    }

    static func extras(_ cmd: String) -> [String: String] {
        all.first(where: { $0.cmd.caseInsensitiveCompare(cmd) == .orderedSame })?.extras ?? [:]
    }

    static func icon(_ cmd: String) -> String {
        switch cmd {
        case "LockDoor", "LockCar": return "lock.fill"
        case "UnLockDoor", "UnlockCar": return "lock.open.fill"
        case "OpenWindow": return "rectangle.expand.vertical"
        case "CloseWindow": return "rectangle.compress.vertical"
        case "WindowSlit": return "rectangle.lefthalf.inset.filled"
        case "SkyWindowLiftUp": return "arrow.up.to.line"
        case "OpenDormer": return "square.dashed"
        case "CloseDormer": return "square.fill"
        case "RemoteSearchCar", "FindCar": return "dot.radiowaves.left.and.right"
        case "OpenEngine": return "power"
        case "CloseEngine": return "poweroff"
        case "FlashLight", "openLightShow", "closeLightShow", "musicLightShow": return "bolt.fill"
        case "Whistle": return "speaker.wave.2.fill"
        case "OpenTrunk", "CloseTrunk": return "shippingbox.fill"
        case "OpenAir", "CloseAir", "openAir", "closeAir", "ReserveCycleOpenAir", "CancelReserveCycleOpenAir": return "snowflake"
        case "UpCarCondition": return "arrow.clockwise"
        case "photograph", "takePhoto": return "camera.fill"
        default: return "slider.horizontal.3"
        }
    }
}
