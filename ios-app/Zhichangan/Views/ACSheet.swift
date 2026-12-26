import SwiftUI

struct ACSheet: View {
    @EnvironmentObject private var model: AppModel
    @State private var temp = 24
    @State private var wind = 3

    var body: some View {
        ZStack {
            DS.canvas.ignoresSafeArea()
            VStack(spacing: 18) {
                Capsule()
                    .fill(DS.separator)
                    .frame(width: 40, height: 5)
                    .padding(.top, 10)
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("空调")
                            .font(.system(size: 21, weight: .bold))
                            .foregroundColor(DS.ink)
                        Text(model.status?.airOff == false ? "当前开启 · \(model.status?.airTemp ?? "")°C" : "当前已关闭")
                            .font(.system(size: 12))
                            .foregroundColor(DS.muted)
                    }
                    Spacer()
                    Button {
                        model.dismissACSheet()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(DS.muted)
                            .frame(width: 32, height: 32)
                            .background(DS.cardAlt)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 22)

                HStack(spacing: 24) {
                    Button {
                        temp = max(16, temp - 1)
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(DS.ink)
                            .frame(width: 44, height: 44)
                            .background(DS.cardAlt)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    VStack(spacing: 3) {
                        Text("\(temp)°")
                            .font(.system(size: 46, weight: .semibold))
                            .foregroundColor(DS.ink)
                        Text("设定温度")
                            .font(.system(size: 11))
                            .foregroundColor(DS.muted)
                    }
                    .frame(width: 120)
                    Button {
                        temp = min(30, temp + 1)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(DS.ink)
                            .frame(width: 44, height: 44)
                            .background(DS.cardAlt)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("风量")
                        .font(.system(size: 12))
                        .foregroundColor(DS.muted)
                    HStack(spacing: 7) {
                        ForEach(1...7, id: \.self) { value in
                            Button {
                                wind = value
                            } label: {
                                Text("\(value)")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(wind == value ? .white : DS.muted)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 40)
                                    .background(wind == value ? DS.accent : DS.cardAlt)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 22)

                HStack(spacing: 12) {
                    PrimaryButton(title: "开启空调") {
                        model.setAC(temp: temp, wind: wind)
                        model.toggleAc(on: true)
                    }
                    Button {
                        model.toggleAc(on: false)
                    } label: {
                        Text("关闭空调")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(DS.ink)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(DS.cardAlt)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 18)
            }
        }
        .onAppear {
            temp = model.acTemp
            wind = model.acWind
        }
    }
}
