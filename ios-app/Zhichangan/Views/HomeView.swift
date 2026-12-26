import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var model: AppModel

    private var car: CarInfo? { model.selectedCar }
    private var status: CarStatus? { model.status }
    private var locked: Bool? { model.optimisticLocked ?? status?.locked }

    var body: some View {
        ZStack {
            DS.canvas.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    header
                    if let car = car {
                        vehicleCard(car)
                        quickActions
                        metricsRow
                        statusSummary
                        locationCard
                        modelFooter(car)
                    } else {
                        emptyCard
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
                Text("车库")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(DS.ink)
                Text(model.isDemo ? "演示模式 · 示例车辆" : "智长安 · 远程控车")
                    .font(.system(size: 13))
                    .foregroundColor(DS.muted)
            }
            Spacer()
            if model.cars.count > 1 {
                Menu {
                    ForEach(model.cars) { item in
                        Button {
                            model.selectCar(item)
                        } label: {
                            Text("\(item.displayName) · \(item.plateNumber)")
                        }
                    }
                } label: {
                    Image(systemName: "car.2.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(DS.accent)
                        .frame(width: 38, height: 38)
                        .background(DS.card)
                        .clipShape(Circle())
                }
            }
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
        .padding(.bottom, 2)
    }

    private var emptyCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if model.loadingCars {
                HStack(spacing: 10) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: DS.accent))
                    Text("正在获取车辆…")
                        .font(.system(size: 15))
                        .foregroundColor(DS.muted)
                }
                .frame(maxWidth: .infinity, minHeight: 72)
            } else {
                Text("暂无车辆")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(DS.ink)
                Text(model.error ?? "请检查网络后重试")
                    .font(.system(size: 14))
                    .foregroundColor(DS.muted)
                PrimaryButton(title: "重新获取") {
                    Task { await model.loadCars() }
                }
            }
        }
        .cardStyle()
    }

    private func vehicleCard(_ car: CarInfo) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(car.displayName)
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(DS.ink)
                        .lineLimit(1)
                    Text([car.confName, car.plateNumber].filter { !$0.isEmpty }.joined(separator: "  ·  "))
                        .font(.system(size: 13))
                        .foregroundColor(DS.inkSoft)
                        .lineLimit(1)
                }
                Spacer()
                HStack(spacing: 4) {
                    Circle()
                        .fill(car.online ? DS.success : DS.faint)
                        .frame(width: 7, height: 7)
                    Text(car.online ? "在线" : "离线")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(car.online ? DS.success : DS.muted)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.white.opacity(0.72))
                .clipShape(Capsule())
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)

            Image("CarHero")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .frame(height: 128)
                .padding(.horizontal, 12)

            HStack(spacing: 8) {
                PillBadge(text: motionText, color: DS.ink)
                PillBadge(text: lockText, color: lockColor)
                if !(status?.airOff ?? true) {
                    PillBadge(text: "空调开启", color: DS.accent)
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)

            Hairline()

            Button {
                model.selectedTab = 2
            } label: {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("剩余续航")
                            .font(.system(size: 12))
                            .foregroundColor(DS.muted)
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text(status?.remainedOilMile.map { String($0) } ?? "—")
                                .font(.system(size: 34, weight: .bold))
                                .foregroundColor(DS.ink)
                            if status?.remainedOilMile != nil {
                                Text("km")
                                    .font(.system(size: 13))
                                    .foregroundColor(DS.muted)
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text(status?.remainingFuel.map { "油量 \($0)%" } ?? "油量 —")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(DS.ink)
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(DS.cardAlt)
                                Capsule().fill(DS.accent)
                                    .frame(width: max(0, min(1, Double(status?.remainingFuel ?? 0) / 100.0)) * geo.size.width)
                            }
                        }
                        .frame(height: 5)
                        if let temp = status?.environmentalTemp {
                            Text("车外 \(Int(temp))°C")
                                .font(.system(size: 12))
                                .foregroundColor(DS.muted)
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(DS.faint)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .buttonStyle(.plain)
        }
        .background(
            LinearGradient(
                colors: [Color.white, Color(red: 0.925, green: 0.961, blue: 1.0)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(Color.white, lineWidth: 1)
        )
    }

    private var motionText: String {
        guard let status = status else {
            return model.loadingStatus ? "获取车况中" : "车况未知"
        }
        if status.vehicleSpeed > 0 { return "行驶中" }
        if !status.engineOff { return "怠速中" }
        return "驻车中"
    }

    private var lockText: String {
        switch locked {
        case .some(true): return "已锁车"
        case .some(false): return "未锁车"
        case .none: return "锁状态未知"
        }
    }

    private var lockColor: Color {
        switch locked {
        case .some(true): return DS.success
        case .some(false): return DS.warning
        case .none: return DS.inkSoft
        }
    }

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "常用操作", trailing: "全部控车") {
                model.selectedTab = 1
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                quickButton(cmd: "UnLockDoor", label: "解锁", icon: "lock.open.fill")
                quickButton(cmd: "LockDoor", label: "锁车", icon: "lock.fill", filled: true)
                quickButton(cmd: "openAir", label: "空调", icon: "snowflake") {
                    model.openACSheet()
                }
                quickButton(cmd: "RemoteSearchCar", label: "寻车", icon: "dot.radiowaves.left.and.right")
            }
        }
    }

    private func quickButton(cmd: String, label: String, icon: String, filled: Bool = false, custom: (() -> Void)? = nil) -> some View {
        Button {
            if let custom = custom {
                custom()
            } else {
                model.triggerControl(cmd, label: label)
            }
        } label: {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(filled ? .white : DS.ink)
                    .frame(height: 26)
                Text(label)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(filled ? .white : DS.ink)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(filled ? DS.accent : DS.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var metricsRow: some View {
        HStack(spacing: 12) {
            MetricCard(
                title: "车内温度",
                value: status?.vehicleTemperature.map { String(format: "%.0f", $0) } ?? "—",
                unit: "°C",
                subtitle: status?.engineOff == true ? "发动机已熄火" : "发动机运行中"
            )
            MetricCard(
                title: "胎压",
                value: tyreSummary,
                unit: "bar",
                subtitle: status?.tyresNormal == true ? "四轮正常" : "请检查胎压"
            )
        }
    }

    private var tyreSummary: String {
        guard let status = status else { return "—" }
        let values = [status.lfTyrePressure, status.rfTyrePressure, status.lrTyrePressure, status.rrTyrePressure].compactMap { $0 }
        guard !values.isEmpty else { return "—" }
        let avg = Double(values.reduce(0, +)) / Double(values.count) / 100.0
        return String(format: "%.2f", avg)
    }

    private var statusSummary: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("车况速览")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(DS.ink)
                Spacer()
                Button {
                    model.selectedTab = 2
                } label: {
                    Text("查看详情")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(DS.accent)
                }
                .buttonStyle(.plain)
            }
            .padding(.bottom, 6)

            VStack(spacing: 0) {
                statusRow(icon: "door.left.hand.open", title: "车门", value: status?.doorsClosed == true ? "全部关闭" : (status == nil ? "—" : "有开启"), ok: status?.doorsClosed == true)
                Hairline()
                statusRow(icon: "rectangle.split.3x1", title: "车窗", value: status?.windowsClosed == true ? "全部关闭" : (status == nil ? "—" : "有开启"), ok: status?.windowsClosed == true)
                Hairline()
                statusRow(icon: "shippingbox.fill", title: "后备箱", value: status?.trunkClosed == true ? "已关闭" : (status == nil ? "—" : "已打开"), ok: status?.trunkClosed == true)
                Hairline()
                statusRow(icon: "power", title: "发动机", value: status?.engineOff == true ? "已熄火" : (status == nil ? "—" : "运行中"), ok: status?.engineOff == true)
            }
            .padding(.horizontal, 16)
            .background(DS.card)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    private func statusRow(icon: String, title: String, value: String, ok: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(DS.accent)
                .frame(width: 28, height: 28)
                .background(DS.fillBlue)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            Text(title)
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(DS.ink)
            Spacer()
            Text(value)
                .font(.system(size: 14))
                .foregroundColor(ok ? DS.success : DS.warning)
        }
        .padding(.vertical, 11)
    }

    private var locationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: "mappin.and.ellipse")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(DS.accent)
                    .frame(width: 34, height: 34)
                    .background(DS.fillBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text("车辆位置")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(DS.ink)
                    Text(locationText)
                        .font(.system(size: 13))
                        .foregroundColor(DS.muted)
                        .lineLimit(1)
                }
                Spacer()
                if status?.lat != nil, status?.lng != nil {
                    Button {
                        openMap()
                    } label: {
                        Text("地图 ›")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(DS.accent)
                    }
                    .buttonStyle(.plain)
                }
            }
            if let status = status {
                HStack(spacing: 10) {
                    miniStat("海拔", status.alti.map { String(format: "%.1fm", $0) } ?? "—")
                    miniStat("航向", status.heading.map { String(format: "%.0f°", $0) } ?? "—")
                    miniStat("卫星", status.satNum.map { "\($0) 颗" } ?? "—")
                }
                if !status.terminalTime.isEmpty || !status.lastUpdatedTime.isEmpty {
                    Text("车机上报 \(status.terminalTime.isEmpty ? status.lastUpdatedTime : status.terminalTime) · \(status.gpsValid ? "GPS 有效" : "GPS 未定位")")
                        .font(.system(size: 12))
                        .foregroundColor(DS.muted)
                }
            }
        }
        .cardStyle()
    }

    private var locationText: String {
        guard let status = status, let lat = status.lat, let lng = status.lng else {
            return "暂无定位数据"
        }
        return String(format: "%.5f, %.5f", lat, lng)
    }

    private func miniStat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 11))
                .foregroundColor(DS.muted)
            Text(value)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(DS.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(DS.cardAlt)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func modelFooter(_ car: CarInfo) -> some View {
        let parts = [car.seriesName, car.confName, car.online ? "在线" : "离线"].filter { !$0.isEmpty }
        return Text(parts.joined(separator: "  ·  "))
            .font(.system(size: 12))
            .foregroundColor(DS.muted)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.top, 4)
    }

    private func openMap() {
        guard let status = status, let lat = status.lat, let lng = status.lng else { return }
        let urlString = "http://maps.apple.com/?ll=\(lat),\(lng)&q=\(car?.plateNumber.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "我的车辆")"
        if let url = URL(string: urlString) {
            UIApplication.shared.open(url)
        }
    }
}
