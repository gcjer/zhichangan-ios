import SwiftUI
import UIKit

private struct Reading: Identifiable {
    let id = UUID()
    let name: String
    let value: String
    var tone: Color = DS.ink
}

struct StatusView: View {
    @EnvironmentObject private var model: AppModel
    @State private var layer = 0

    private let layerTitles = ["车门", "车窗", "胎压", "灯光"]

    private var status: CarStatus? { model.status }
    private var car: CarInfo? { model.selectedCar }

    var body: some View {
        ZStack {
            DS.canvas.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    header
                    layerPicker
                    if let status = status {
                        diagramCard(status)
                        overviewCard(status)
                        detailsSections(status)
                        locationCard(status)
                    } else {
                        emptyCard
                    }
                    if let car = car {
                        let parts = [car.seriesName, car.confName, car.online ? "在线" : "离线"].filter { !$0.isEmpty }
                        Text(parts.joined(separator: "  ·  "))
                            .font(.system(size: 12))
                            .foregroundColor(DS.muted)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, 4)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("车况")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(DS.ink)
                Text(status?.terminalTime.isEmpty == false ? "上报 \(status?.terminalTime ?? "")" : "车辆状态全景")
                    .font(.system(size: 13))
                    .foregroundColor(DS.muted)
                    .lineLimit(1)
            }
            Spacer()
            Button {
                model.refreshLatestStatus()
            } label: {
                Group {
                    if model.refreshingLatest || model.loadingStatus {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: DS.accent))
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(DS.accent)
                    }
                }
                .frame(width: 38, height: 38)
                .background(DS.card)
                .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .disabled(model.refreshingLatest || model.loadingStatus)
        }
    }

    private var layerPicker: some View {
        Picker("车况图层", selection: $layer) {
            ForEach(0..<layerTitles.count, id: \.self) { index in
                Text(layerTitles[index]).tag(index)
            }
        }
        .pickerStyle(.segmented)
    }

    private var emptyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            if model.loadingStatus {
                HStack(spacing: 10) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: DS.accent))
                    Text("正在获取车况…")
                        .font(.system(size: 15))
                        .foregroundColor(DS.muted)
                }
            } else {
                Text("暂无车况")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(DS.ink)
                Text(model.error ?? "请点击右上角刷新")
                    .font(.system(size: 14))
                    .foregroundColor(DS.muted)
                PrimaryButton(title: "刷新车况") {
                    model.refreshLatestStatus()
                }
            }
        }
        .cardStyle()
    }

    private func readings(for layer: Int, _ status: CarStatus) -> [Reading] {
        switch layer {
        case 0:
            return [
                Reading(name: "左前门", value: status.leftFrontDoor == 0 ? "已关闭" : "已打开", tone: status.leftFrontDoor == 0 ? DS.ink : DS.warning),
                Reading(name: "右前门", value: status.rightFrontDoor == 0 ? "已关闭" : "已打开", tone: status.rightFrontDoor == 0 ? DS.ink : DS.warning),
                Reading(name: "左后门", value: status.leftRearDoor == 0 ? "已关闭" : "已打开", tone: status.leftRearDoor == 0 ? DS.ink : DS.warning),
                Reading(name: "右后门", value: status.rightRearDoor == 0 ? "已关闭" : "已打开", tone: status.rightRearDoor == 0 ? DS.ink : DS.warning)
            ]
        case 1:
            return [
                Reading(name: "左前窗", value: status.leftFrontWindow == 0 ? "已关闭" : "已开启", tone: status.leftFrontWindow == 0 ? DS.ink : DS.warning),
                Reading(name: "右前窗", value: status.rightFrontWindow == 0 ? "已关闭" : "已开启", tone: status.rightFrontWindow == 0 ? DS.ink : DS.warning),
                Reading(name: "左后窗", value: status.leftRearWindow == 0 ? "已关闭" : "已开启", tone: status.leftRearWindow == 0 ? DS.ink : DS.warning),
                Reading(name: "右后窗", value: status.rightRearWindow == 0 ? "已关闭" : "已开启", tone: status.rightRearWindow == 0 ? DS.ink : DS.warning)
            ]
        case 2:
            return [
                tyreReading("左前", status.lfTyrePressure, status.lfPressureWarning),
                tyreReading("右前", status.rfTyrePressure, status.rfPressureWarning),
                tyreReading("左后", status.lrTyrePressure, status.lrPressureWarning),
                tyreReading("右后", status.rrTyrePressure, status.rrPressureWarning)
            ]
        default:
            return [
                Reading(name: "前雾灯", value: onOff(status.frontFogLight, off: "已关闭", on: "已开启"), tone: status.frontFogLight == 0 ? DS.ink : DS.warning),
                Reading(name: "右转向", value: onOff(status.rightTurnSignal, off: "已关闭", on: "已开启"), tone: status.rightTurnSignal == 0 ? DS.ink : DS.warning),
                Reading(name: "左转向", value: onOff(status.leftTurnSignal, off: "已关闭", on: "已开启"), tone: status.leftTurnSignal == 0 ? DS.ink : DS.warning),
                Reading(name: "后雾灯", value: onOff(status.rearFogLight, off: "已关闭", on: "已开启"), tone: status.rearFogLight == 0 ? DS.ink : DS.warning)
            ]
        }
    }

    private func tyreReading(_ name: String, _ pressure: Int?, _ warning: Int) -> Reading {
        let alert = warning != 0 || (pressure != nil && !(190...290).contains(pressure ?? 0))
        let value = pressure.map { String(format: "%.2f bar", Double($0) / 100.0) } ?? "—"
        return Reading(name: name, value: alert ? "\(value) !" : value, tone: alert ? DS.danger : DS.ink)
    }

    private func diagramCard(_ status: CarStatus) -> some View {
        VStack(spacing: 10) {
            Image("CarTop")
                .resizable()
                .scaledToFit()
                .frame(height: 190)
                .frame(maxWidth: .infinity)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(readings(for: layer, status)) { item in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name)
                            .font(.system(size: 12))
                            .foregroundColor(DS.muted)
                        Text(item.value)
                            .font(.system(size: layer == 2 ? 18 : 15, weight: .semibold))
                            .foregroundColor(item.tone)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(DS.cardAlt)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
        }
        .cardStyle(padding: 14)
    }

    private func overviewCard(_ status: CarStatus) -> some View {
        let items: [Reading]
        switch layer {
        case 0:
            items = [
                Reading(name: "门锁", value: status.locked ? "已锁车" : "未锁车", tone: status.locked ? DS.success : DS.warning),
                Reading(name: "前机盖", value: status.hood == 0 ? "已关闭" : "已打开", tone: status.hood == 0 ? DS.ink : DS.warning),
                Reading(name: "后备箱", value: status.trunkClosed ? "已关闭" : "已打开", tone: status.trunkClosed ? DS.ink : DS.warning)
            ]
        case 1:
            items = [
                Reading(name: "车窗", value: status.windowsClosed ? "全部关闭" : "有开启", tone: status.windowsClosed ? DS.ink : DS.warning),
                Reading(name: "天窗", value: status.sunroof == 0 ? "已关闭" : "已开启", tone: status.sunroof == 0 ? DS.ink : DS.warning),
                Reading(name: "空调", value: status.airOff ? "已关闭" : "已开启", tone: status.airOff ? DS.ink : DS.accent)
            ]
        case 2:
            items = [
                Reading(name: "胎压", value: status.tyresNormal ? "正常" : "异常", tone: status.tyresNormal ? DS.success : DS.danger),
                Reading(name: "电瓶", value: fmt(status.batteryVoltage, "%.1f", fallback: "—") + "V"),
                Reading(name: "总里程", value: fmt(status.totalOdometer, "%.0f", fallback: "—") + "km")
            ]
        default:
            items = [
                Reading(name: "近光灯", value: onOff(status.lowBeam), tone: status.lowBeam == 0 ? DS.ink : DS.warning),
                Reading(name: "远光灯", value: onOff(status.highBeam), tone: status.highBeam == 0 ? DS.ink : DS.warning),
                Reading(name: "位置灯", value: onOff(status.positionLight), tone: status.positionLight == 0 ? DS.ink : DS.warning)
            ]
        }
        return HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                if index > 0 {
                    Rectangle()
                        .fill(DS.separator)
                        .frame(width: 1, height: 26)
                }
                VStack(spacing: 3) {
                    Text(item.name)
                        .font(.system(size: 12))
                        .foregroundColor(DS.muted)
                    Text(item.value)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(item.tone)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 14)
        .background(DS.card)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func detailsSections(_ status: CarStatus) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("详细数据")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(DS.ink)
                .padding(.top, 4)

            detailGroup(title: "车辆状态", rows: [
                ("门锁", status.locked ? "已锁车" : "未锁车", status.locked ? DS.success : DS.warning),
                ("车门", status.doorsClosed ? "全部关闭" : "有开启", status.doorsClosed ? DS.ink : DS.warning),
                ("车窗", status.windowsClosed ? "全部关闭" : "有开启", status.windowsClosed ? DS.ink : DS.warning),
                ("天窗", status.sunroof == 0 ? "已关闭" : "已开启", status.sunroof == 0 ? DS.ink : DS.warning),
                ("后备箱", status.trunkClosed ? "已关闭" : "已打开", status.trunkClosed ? DS.ink : DS.warning),
                ("前机盖", status.hood == 0 ? "已关闭" : "已打开", status.hood == 0 ? DS.ink : DS.warning),
                ("发动机", status.engineOff ? "已熄火" : "运行中", status.engineOff ? DS.ink : DS.success),
                ("空调", status.airOff ? "已关闭" : "已开启 \(status.airTemp)°C", status.airOff ? DS.ink : DS.accent)
            ])

            detailGroup(title: "能源与续航", rows: [
                ("剩余续航", fmtInt(status.remainedOilMile, suffix: " km"), DS.ink),
                ("油量", fmtInt(status.remainingFuel, suffix: " %"), DS.ink),
                ("百公里油耗", fmt(status.fuelConsumption100km, "%.1f", fallback: "—") + " L", DS.ink),
                ("电瓶电压", fmt(status.batteryVoltage, "%.1f", fallback: "—") + " V", DS.ink),
                ("总里程", fmt(status.totalOdometer, "%.0f", fallback: "—") + " km", DS.ink),
                ("车内温度", fmt(status.vehicleTemperature, "%.0f", fallback: "—") + "°C", DS.ink),
                ("车外温度", fmt(status.environmentalTemp, "%.0f", fallback: "—") + "°C", DS.ink),
                ("水温", fmt(status.engineWaterTemp, "%.1f", fallback: "—") + "°C", DS.ink)
            ])

            detailGroup(title: "四轮胎压", rows: [
                ("左前轮", tyreText(status.lfTyrePressure, status.lfPressureWarning), tyreTone(status.lfTyrePressure, status.lfPressureWarning)),
                ("右前轮", tyreText(status.rfTyrePressure, status.rfPressureWarning), tyreTone(status.rfTyrePressure, status.rfPressureWarning)),
                ("左后轮", tyreText(status.lrTyrePressure, status.lrPressureWarning), tyreTone(status.lrTyrePressure, status.lrPressureWarning)),
                ("右后轮", tyreText(status.rrTyrePressure, status.rrPressureWarning), tyreTone(status.rrTyrePressure, status.rrPressureWarning))
            ])

            detailGroup(title: "灯光", rows: [
                ("位置灯", onOff(status.positionLight), status.positionLight == 0 ? DS.ink : DS.warning),
                ("近光灯", onOff(status.lowBeam), status.lowBeam == 0 ? DS.ink : DS.warning),
                ("远光灯", onOff(status.highBeam), status.highBeam == 0 ? DS.ink : DS.warning),
                ("前雾灯", onOff(status.frontFogLight), status.frontFogLight == 0 ? DS.ink : DS.warning),
                ("后雾灯", onOff(status.rearFogLight), status.rearFogLight == 0 ? DS.ink : DS.warning),
                ("左转向", onOff(status.leftTurnSignal), status.leftTurnSignal == 0 ? DS.ink : DS.warning),
                ("右转向", onOff(status.rightTurnSignal), status.rightTurnSignal == 0 ? DS.ink : DS.warning)
            ])

            detailGroup(title: "空气与舒适", rows: [
                ("PM2.5", fmtInt(status.pm25), airTone(status.pm25)),
                ("车内空气质量", airQualityText(status), airTone(status.pm25)),
                ("空调设定温度", fmt(status.airSetTemp, "%.0f", fallback: "—") + "°C", DS.ink),
                ("空调风量", status.airWind.isEmpty ? "—" : "\(status.airWind) 档", DS.ink),
                ("内循环", status.airRecycleStatus == 1 ? "开启" : "关闭", DS.ink),
                ("座椅加热/通风", seatText(status.seatHeatingOrVentilation), DS.ink)
            ])

            detailGroup(title: "车辆健康", rows: healthRows(status))
        }
    }

    private func detailGroup(title: String, rows: [(String, String, Color)]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(DS.muted)
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                    if index > 0 { Hairline() }
                    InfoRow(label: row.0, value: row.1, tone: row.2)
                }
            }
            .padding(.horizontal, 14)
            .background(DS.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private func tyreText(_ pressure: Int?, _ warning: Int) -> String {
        let value = pressure.map { String(format: "%.2f bar", Double($0) / 100.0) } ?? "—"
        let alert = warning != 0 || (pressure != nil && !(190...290).contains(pressure ?? 0))
        return alert ? "\(value) · 异常" : value
    }

    private func tyreTone(_ pressure: Int?, _ warning: Int) -> Color {
        let alert = warning != 0 || (pressure != nil && !(190...290).contains(pressure ?? 0))
        return alert ? DS.danger : DS.ink
    }

    private func airTone(_ pm25: Int?) -> Color {
        guard let pm25 = pm25 else { return DS.muted }
        if pm25 <= 35 { return DS.success }
        if pm25 <= 75 { return DS.warning }
        return DS.danger
    }

    private func airQualityText(_ status: CarStatus) -> String {
        switch status.airQualityInCarLevel {
        case 0: return "优"
        case 1: return "良"
        case 2: return "轻度污染"
        default:
            guard let pm25 = status.pm25 else { return "—" }
            if pm25 <= 35 { return "优" }
            if pm25 <= 75 { return "良" }
            return "污染"
        }
    }

    private func seatText(_ value: Int?) -> String {
        guard let value = value else { return "—" }
        switch value {
        case 0: return "关闭"
        case 1: return "加热"
        case 2: return "通风"
        default: return "状态 \(value)"
        }
    }

    private func healthRows(_ status: CarStatus) -> [(String, String, Color)] {
        func row(_ name: String, _ ok: Bool) -> (String, String, Color) {
            (name, ok ? "正常" : "异常", ok ? DS.success : DS.danger)
        }
        return [
            row("ABS 系统", status.absStatus == 0),
            row("安全气囊", status.airbagSystemStatus == 0),
            row("车身稳定", status.vehicleStabilityControlSystemStatus == 0),
            row("胎压", status.tyresNormal),
            row("机油压力", status.lowOilPressureFlag == 0),
            row("钥匙电量", status.keyLowPower == 0)
        ]
    }

    private func locationCard(_ status: CarStatus) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("车辆位置")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(DS.ink)
                Spacer()
                if status.lat != nil, status.lng != nil {
                    Button {
                        openMap(status)
                    } label: {
                        Text("打开地图 ›")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(DS.accent)
                    }
                    .buttonStyle(.plain)
                }
            }
            .cardStyle(padding: 14)
            .overlay(alignment: .bottom) {
                EmptyView()
            }

            VStack(spacing: 0) {
                InfoRow(label: "经纬度", value: coordinateText(status))
                Hairline()
                InfoRow(label: "海拔", value: fmt(status.alti, "%.1f", fallback: "—") + " m")
                Hairline()
                InfoRow(label: "航向", value: fmt(status.heading, "%.1f", fallback: "—") + "°")
                Hairline()
                InfoRow(label: "卫星", value: fmtInt(status.satNum, suffix: " 颗"))
                Hairline()
                InfoRow(label: "GPS 状态", value: status.gpsValid ? "有效" : "未定位", tone: status.gpsValid ? DS.success : DS.muted)
                Hairline()
                InfoRow(label: "车机上报", value: status.terminalTime.isEmpty ? (status.lastUpdatedTime.isEmpty ? "—" : status.lastUpdatedTime) : status.terminalTime)
            }
            .padding(.horizontal, 14)
            .background(DS.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private func coordinateText(_ status: CarStatus) -> String {
        guard let lat = status.lat, let lng = status.lng else { return "—" }
        return String(format: "%.5f, %.5f", lat, lng)
    }

    private func openMap(_ status: CarStatus) {
        guard let lat = status.lat, let lng = status.lng else { return }
        let urlString = "http://maps.apple.com/?ll=\(lat),\(lng)&q=我的车辆"
        if let url = URL(string: urlString) {
            UIApplication.shared.open(url)
        }
    }
}
