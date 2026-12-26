import Foundation

struct LoginResult {
    let accessToken: String
    let refreshToken: String
    let expiresIn: Double
}

struct ApiError: LocalizedError {
    let code: Int
    let message: String
    var errorDescription: String? { message }
}

enum ControlResult: Equatable {
    case completed
    case sentUnconfirmed
}

enum ControlLevel {
    case neutral
    case pending
    case success
    case error
}

struct ControlLog: Identifiable {
    let id = UUID()
    let label: String
    let detail: String
    let level: ControlLevel
    let date = Date()
}

struct PendingControl {
    let cmd: String
    let label: String
    let extras: [String: String]

    init(cmd: String, label: String, extras: [String: String] = [:]) {
        self.cmd = cmd
        self.label = label
        self.extras = extras
    }
}

func jsonString(_ object: [String: Any], _ key: String, _ fallback: String = "") -> String {
    if let value = object[key] as? String { return value }
    if let value = object[key] as? NSNumber { return value.stringValue }
    return fallback
}

func jsonInt(_ object: [String: Any], _ key: String, _ fallback: Int = 0) -> Int {
    if let value = object[key] as? Int { return value }
    if let value = object[key] as? NSNumber { return value.intValue }
    if let value = object[key] as? String, let parsed = Int(value) { return parsed }
    return fallback
}

func jsonDouble(_ object: [String: Any], _ key: String, _ fallback: Double? = nil) -> Double? {
    if let value = object[key] as? Double { return value }
    if let value = object[key] as? NSNumber { return value.doubleValue }
    if let value = object[key] as? String, let parsed = Double(value) { return parsed }
    return fallback
}

func jsonBool(_ object: [String: Any], _ key: String, _ fallback: Bool = false) -> Bool {
    if let value = object[key] as? Bool { return value }
    if let value = object[key] as? NSNumber { return value.boolValue }
    if let value = object[key] as? String {
        return value == "1" || value.lowercased() == "true"
    }
    return fallback
}

struct CarInfo: Identifiable, Equatable {
    let carId: String
    let carName: String
    let confName: String
    let seriesName: String
    let vin: String
    let plateNumber: String
    let deviceStatus: Int
    let isNev: Int

    var id: String { carId }
    var online: Bool { deviceStatus == 1 }
    var displayName: String {
        let series = seriesName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !series.isEmpty { return series }
        if !carName.isEmpty { return carName }
        return "我的车辆"
    }
    var modelShort: String {
        let s = seriesName.replacingOccurrences(of: " ", with: "")
        if s.caseInsensitiveCompare("逸动PLUS") == .orderedSame { return "PLUS" }
        return s.isEmpty ? "PLUS" : s
    }

    static func from(_ object: [String: Any]) -> CarInfo {
        let name = jsonString(object, "carName", "我的车辆")
        return CarInfo(
            carId: jsonString(object, "carId"),
            carName: name.isEmpty ? "我的车辆" : name,
            confName: jsonString(object, "confName"),
            seriesName: jsonString(object, "seriesName", "逸动PLUS"),
            vin: jsonString(object, "vin"),
            plateNumber: jsonString(object, "plateNumber"),
            deviceStatus: jsonInt(object, "deviceStatus"),
            isNev: jsonInt(object, "isNev")
        )
    }
}

struct CarStatus {
    var leftFrontDoor = 0
    var rightFrontDoor = 0
    var leftRearDoor = 0
    var rightRearDoor = 0
    var driverDoorLock = 0
    var passengerDoorLock = 0
    var leftRearDoorLock = 0
    var rightRearDoorLock = 0
    var leftFrontWindow = 0
    var rightFrontWindow = 0
    var leftRearWindow = 0
    var rightRearWindow = 0
    var trunk = 0
    var hood = 0
    var sunroof = 0
    var engineStatus = 0
    var engineWaterTemp: Double?
    var airStatus = "0"
    var airTemp = ""
    var airWind = ""
    var vehicleTemperature: Double?
    var environmentalTemp: Double?
    var fuelLeftover: Double?
    var remainedOilMile: Int?
    var remainingFuel: Int?
    var lfTyrePressure: Int?
    var rfTyrePressure: Int?
    var lrTyrePressure: Int?
    var rrTyrePressure: Int?
    var batteryVoltage: Double?
    var totalOdometer: Double?
    var vehicleSpeed = 0.0
    var lat: Double?
    var lng: Double?
    var gpsTime = ""
    var terminalTime = ""
    var lastUpdatedTime = ""
    var fuelConsumption100km: Double?
    var pm25: Int?
    var airQualityInCarLevel: Int?
    var airSetTemp: Double?
    var airRecycleStatus: Int?
    var seatHeatingOrVentilation: Int?
    var alti: Double?
    var heading: Double?
    var satNum: Int?
    var gpsValid = false
    var positionLight = 0
    var lowBeam = 0
    var highBeam = 0
    var frontFogLight = 0
    var rearFogLight = 0
    var leftTurnSignal = 0
    var rightTurnSignal = 0
    var absStatus = 0
    var airbagSystemStatus = 0
    var vehicleStabilityControlSystemStatus = 0
    var lowOilPressureFlag = 0
    var keyLowPower = 0
    var lfPressureWarning = 0
    var rfPressureWarning = 0
    var lrPressureWarning = 0
    var rrPressureWarning = 0
    var fuelPressureLowFlag = 0

    var locked: Bool {
        driverDoorLock == 0 && passengerDoorLock == 0 && leftRearDoorLock == 0 && rightRearDoorLock == 0
    }
    var parked: Bool { vehicleSpeed == 0.0 && engineOff }
    var doorsClosed: Bool {
        leftFrontDoor == 0 && rightFrontDoor == 0 && leftRearDoor == 0 && rightRearDoor == 0
    }
    var windowsClosed: Bool {
        leftFrontWindow == 0 && rightFrontWindow == 0 && leftRearWindow == 0 && rightRearWindow == 0
    }
    var trunkClosed: Bool { trunk == 0 }
    var engineOff: Bool { engineStatus == 0 }
    var airOff: Bool { airStatus == "0" || airStatus.isEmpty }
    var tyresNormal: Bool {
        let values = [lfTyrePressure, rfTyrePressure, lrTyrePressure, rrTyrePressure]
        if values.contains(where: { $0 == nil }) { return false }
        let ok = values.compactMap { $0 }.allSatisfy { (190...290).contains($0) }
        return ok && lfPressureWarning == 0 && rfPressureWarning == 0 &&
            lrPressureWarning == 0 && rrPressureWarning == 0 && fuelPressureLowFlag == 0
    }
    var lightsAllOff: Bool {
        positionLight == 0 && lowBeam == 0 && highBeam == 0 &&
            frontFogLight == 0 && rearFogLight == 0 &&
            leftTurnSignal == 0 && rightTurnSignal == 0
    }
    var allHealthy: Bool {
        absStatus == 0 && airbagSystemStatus == 0 &&
            vehicleStabilityControlSystemStatus == 0 && lowOilPressureFlag == 0 &&
            keyLowPower == 0 && tyresNormal
    }

    static func from(_ object: [String: Any]) -> CarStatus {
        let air = object["air"] as? [String: Any]
        var s = CarStatus()
        s.leftFrontDoor = jsonInt(object, "leftFrontDoor")
        s.rightFrontDoor = jsonInt(object, "rightFrontDoor")
        s.leftRearDoor = jsonInt(object, "leftRearDoor")
        s.rightRearDoor = jsonInt(object, "rightRearDoor")
        s.driverDoorLock = jsonInt(object, "driverDoorLock")
        s.passengerDoorLock = jsonInt(object, "passengerDoorLock")
        s.leftRearDoorLock = jsonInt(object, "leftRearDoorLock")
        s.rightRearDoorLock = jsonInt(object, "rightRearDoorLock")
        s.leftFrontWindow = jsonInt(object, "leftFrontDoorrWindow")
        s.rightFrontWindow = jsonInt(object, "rightFrontDoorrWindow")
        s.leftRearWindow = jsonInt(object, "leftRearDoorrWindow")
        s.rightRearWindow = jsonInt(object, "rightRearDoorrWindow")
        s.trunk = jsonInt(object, "trunk")
        s.hood = jsonInt(object, "hood")
        s.sunroof = jsonInt(object, "sunroof")
        s.engineStatus = jsonInt(object, "engineStatus")
        s.engineWaterTemp = jsonDouble(object, "engineWaterTemp")
        if let air = air {
            s.airStatus = jsonString(air, "status", "0")
            s.airTemp = jsonString(air, "temperature")
            s.airWind = jsonString(air, "wind")
        } else {
            s.airStatus = jsonString(object, "airStatus", "0")
            s.airTemp = jsonString(object, "airConditioningSetTemperature")
        }
        s.vehicleTemperature = jsonDouble(object, "vehicleTemperature")
        s.environmentalTemp = jsonDouble(object, "environmentalTemp")
        s.fuelLeftover = jsonDouble(object, "fuelLeftover")
        s.remainedOilMile = jsonDouble(object, "remainedOilMile").map { Int($0) }
        s.remainingFuel = jsonDouble(object, "remainingFuel").map { Int($0) }
        s.lfTyrePressure = jsonDouble(object, "lfTyrePressure").map { Int($0) }
        s.rfTyrePressure = jsonDouble(object, "rfTyrePressure").map { Int($0) }
        s.lrTyrePressure = jsonDouble(object, "lrTyrePressure").map { Int($0) }
        s.rrTyrePressure = jsonDouble(object, "rrTyrePressure").map { Int($0) }
        s.batteryVoltage = jsonDouble(object, "batteryVoltage")
        s.totalOdometer = jsonDouble(object, "totalOdometer")
        s.vehicleSpeed = jsonDouble(object, "vehicleSpeed", 0.0) ?? 0.0
        s.lat = jsonDouble(object, "lat")
        s.lng = jsonDouble(object, "lng")
        s.gpsTime = jsonString(object, "gpsTime")
        s.terminalTime = jsonString(object, "terminalTime")
        s.lastUpdatedTime = jsonString(object, "lastUpdatedTime")
        s.fuelConsumption100km = jsonDouble(object, "fuelConsumption100km")
        s.pm25 = jsonDouble(object, "pm25").map { Int($0) }
        s.airQualityInCarLevel = jsonDouble(object, "airQualityInCarLevel").map { Int($0) }
        s.airSetTemp = jsonDouble(object, "airConditioningSetTemperature")
        s.airRecycleStatus = jsonDouble(object, "airRecycleStatus").map { Int($0) }
        s.seatHeatingOrVentilation = jsonDouble(object, "seatHeatingOrVentilation").map { Int($0) }
        s.alti = jsonDouble(object, "alti")
        s.heading = jsonDouble(object, "heading")
        s.satNum = jsonDouble(object, "satNum").map { Int($0) }
        s.gpsValid = jsonBool(object, "isValidGps") || jsonBool(object, "validGps")
        s.positionLight = jsonInt(object, "positionLight")
        s.lowBeam = jsonInt(object, "lowBeam")
        s.highBeam = jsonInt(object, "highBeam")
        s.frontFogLight = jsonInt(object, "frontFogLight")
        s.rearFogLight = jsonInt(object, "rearFogLight")
        s.leftTurnSignal = jsonInt(object, "leftTurnSignal")
        s.rightTurnSignal = jsonInt(object, "rightTurnSignal")
        s.absStatus = jsonInt(object, "absStatus")
        s.airbagSystemStatus = jsonInt(object, "airbagSystemStatus")
        s.vehicleStabilityControlSystemStatus = jsonInt(object, "vehicleStabilityControlSystemStatus")
        s.lowOilPressureFlag = jsonInt(object, "lowOilPressureFlag")
        s.keyLowPower = jsonInt(object, "keyLowPower")
        s.lfPressureWarning = jsonInt(object, "lfPressureWarning")
        s.rfPressureWarning = jsonInt(object, "rfPressureWarning")
        s.lrPressureWarning = jsonInt(object, "lrPressureWarning")
        s.rrPressureWarning = jsonInt(object, "rrPressureWarning")
        s.fuelPressureLowFlag = jsonInt(object, "fulePressureLowFlag")
        return s
    }

    static func demo() -> CarStatus {
        var s = CarStatus()
        s.engineWaterTemp = 92.2
        s.airStatus = "0"
        s.airTemp = "26"
        s.airWind = "3"
        s.vehicleTemperature = 28.0
        s.environmentalTemp = 4.0
        s.fuelLeftover = 20.0
        s.remainedOilMile = 317
        s.remainingFuel = 50
        s.lfTyrePressure = 223
        s.rfTyrePressure = 219
        s.lrTyrePressure = 230
        s.rrTyrePressure = 230
        s.batteryVoltage = 13.1
        s.totalOdometer = 54342.5
        s.vehicleSpeed = 0.0
        s.lat = 31.3516516
        s.lng = 120.6777833
        s.terminalTime = "2026-12-25 10:26:42"
        s.fuelConsumption100km = 7.9
        s.pm25 = 0
        s.airQualityInCarLevel = 0
        s.airSetTemp = 18.0
        s.airRecycleStatus = 1
        s.seatHeatingOrVentilation = 1
        s.alti = 7.7
        s.heading = 169.65
        s.satNum = 36
        s.gpsValid = true
        return s
    }
}

extension CarStatus {
    mutating func applyDemoLock(locked: Bool) {
        let value = locked ? 0 : 1
        driverDoorLock = value
        passengerDoorLock = value
        leftRearDoorLock = value
        rightRearDoorLock = value
    }
}
