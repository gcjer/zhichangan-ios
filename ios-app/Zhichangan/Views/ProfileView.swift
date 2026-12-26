import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.openURL) private var openURL
    @State private var confirmLogout = false

    private var maskedPhone: String {
        let phone = model.mobile
        if phone.count >= 11 {
            return "\(phone.prefix(3)) **** \(phone.suffix(4))"
        }
        return phone.isEmpty ? "我的账号" : phone
    }

    var body: some View {
        ZStack {
            DS.canvas.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    header
                    garageCard
                    shortcutCard
                    settingsCard
                    about
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
        }
        .alert("退出当前账号？", isPresented: $confirmLogout) {
            Button("取消", role: .cancel) {}
            Button("退出登录", role: .destructive) {
                model.logout()
            }
        } message: {
            Text("退出后会清除本机保存的登录凭据与控车码，下次使用需要重新登录。")
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: "person.fill")
                .font(.system(size: 25, weight: .medium))
                .foregroundColor(DS.accent)
                .frame(width: 54, height: 54)
                .background(DS.card)
                .clipShape(Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(maskedPhone)
                    .font(.system(size: 21, weight: .bold))
                    .foregroundColor(DS.ink)
                Text(model.isDemo ? "演示模式 · 无需账号" : "长安汽车账号 · 登录有效")
                    .font(.system(size: 13))
                    .foregroundColor(DS.muted)
            }
            Spacer()
        }
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    private var garageCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("我的车库")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(DS.inkSoft)
                Spacer()
                if model.cars.count > 1 {
                    Menu {
                        ForEach(model.cars) { car in
                            Button {
                                model.selectCar(car)
                            } label: {
                                Text("\(car.displayName) · \(car.plateNumber)")
                            }
                        }
                    } label: {
                        Text("切换车辆 ›")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(DS.accent)
                    }
                } else {
                    Text(model.loadingCars ? "加载中…" : "当前车辆")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(DS.accent)
                }
            }
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(model.selectedCar?.displayName ?? (model.loadingCars ? "正在同步" : "暂无车辆"))
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(DS.ink)
                        .lineLimit(1)
                    Text(model.selectedCar?.plateNumber.isEmpty == false ? model.selectedCar?.plateNumber ?? "" : "当前账号")
                        .font(.system(size: 14))
                        .foregroundColor(DS.inkSoft)
                    if let car = model.selectedCar {
                        Text("\(car.confName) · \(car.online ? "在线" : "离线")")
                            .font(.system(size: 12))
                            .foregroundColor(DS.muted)
                    }
                }
                Spacer()
                if model.selectedCar != nil {
                    Image("CarHero")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 140, height: 62)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color(red: 0.925, green: 0.961, blue: 1.0), Color.white],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var shortcutCard: some View {
        HStack(spacing: 0) {
            shortcut(icon: "key.fill", title: "控车码", detail: model.pinReady ? "已保存" : "未设置") {
                model.requestPinSheet()
            }
            Rectangle().fill(DS.separator).frame(width: 0.5, height: 56)
            shortcut(icon: "car.2.fill", title: "车辆切换", detail: "\(model.cars.count) 辆") {
                if let first = model.cars.first, model.cars.count == 1 {
                    model.selectCar(first)
                }
            }
            Rectangle().fill(DS.separator).frame(width: 0.5, height: 56)
            shortcut(icon: "clock.arrow.circlepath", title: "操作记录", detail: "\(model.logs.count) 条") {
                model.selectedTab = 1
            }
        }
        .padding(.vertical, 6)
        .background(DS.card)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func shortcut(icon: String, title: String, detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(DS.accent)
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(DS.ink)
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundColor(DS.muted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }

    private var settingsCard: some View {
        VStack(spacing: 0) {
            settingRow(icon: "key.slash.fill", title: "清除控车码", detail: model.pinReady ? "已保存" : "未设置", destructive: model.pinReady) {
                if model.pinReady {
                    model.clearSavedPin()
                }
            }
            Hairline()
            settingRow(icon: "arrow.up.circle.fill", title: "检查更新", detail: "v1.0.0 (1)") {
                if let url = URL(string: "https://github.com/gcjer/zhichangan-ios/releases/latest") {
                    openURL(url)
                }
            }
            Hairline()
            settingRow(icon: "info.circle.fill", title: "关于智长安", detail: "iOS 原生版") {
                if let url = URL(string: "https://github.com/gcjer/zhichangan-ios") {
                    openURL(url)
                }
            }
        }
        .padding(.horizontal, 14)
        .background(DS.card)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func settingRow(icon: String, title: String, detail: String, destructive: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(destructive ? DS.danger : DS.accent)
                    .frame(width: 30, height: 30)
                    .background(destructive ? DS.dangerSoft : DS.fillBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                Text(title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(destructive ? DS.danger : DS.ink)
                Spacer()
                Text(detail)
                    .font(.system(size: 13))
                    .foregroundColor(DS.muted)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(DS.faint)
            }
            .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
    }

    private var about: some View {
        VStack(spacing: 10) {
            Button {
                confirmLogout = true
            } label: {
                Text("退出登录")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(DS.danger)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(DS.dangerSoft)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
            Text("智长安 1.0.0 (1) · 仅用于个人车辆远程控制")
                .font(.system(size: 12))
                .foregroundColor(DS.muted)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding(.top, 8)
    }
}
