import SwiftUI

struct PinSheet: View {
    @EnvironmentObject private var model: AppModel
    @State private var pin = ""

    private let keys: [[String]] = [
        ["1", "2", "3"],
        ["4", "5", "6"],
        ["7", "8", "9"],
        ["清空", "0", "删除"]
    ]

    var body: some View {
        ZStack {
            DS.canvas.ignoresSafeArea()
            VStack(spacing: 16) {
                Capsule()
                    .fill(DS.separator)
                    .frame(width: 40, height: 5)
                    .padding(.top, 10)
                VStack(spacing: 6) {
                    Text("请输入控车码")
                        .font(.system(size: 21, weight: .bold))
                        .foregroundColor(DS.ink)
                    Text("控车码将加密保存在本机钥匙串，可在「我的」中清除")
                        .font(.system(size: 12))
                        .foregroundColor(DS.muted)
                        .multilineTextAlignment(.center)
                }
                HStack(spacing: 14) {
                    ForEach(0..<6, id: \.self) { index in
                        Circle()
                            .fill(index < pin.count ? DS.accent : DS.cardAlt)
                            .frame(width: 14, height: 14)
                            .overlay(
                                Circle().stroke(DS.stroke, lineWidth: index < pin.count ? 0 : 1)
                            )
                    }
                }
                .padding(.vertical, 6)

                VStack(spacing: 10) {
                    ForEach(keys, id: \.self) { row in
                        HStack(spacing: 10) {
                            ForEach(row, id: \.self) { key in
                                keyButton(key)
                            }
                        }
                    }
                }
                .padding(.horizontal, 22)

                PrimaryButton(title: "确认控车码", enabled: pin.count == 6) {
                    model.submitPin(pin)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 18)
            }
        }
        .onAppear {
            pin = ""
        }
    }

    private func keyButton(_ key: String) -> some View {
        Button {
            if key == "清空" {
                pin = ""
            } else if key == "删除" {
                if !pin.isEmpty { pin.removeLast() }
            } else if pin.count < 6 {
                pin.append(key)
            }
        } label: {
            Text(key)
                .font(.system(size: key.count > 1 ? 13 : 21, weight: key.count > 1 ? .medium : .semibold))
                .foregroundColor(key.count > 1 ? DS.muted : DS.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(key.count > 1 ? Color.clear : DS.card)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
