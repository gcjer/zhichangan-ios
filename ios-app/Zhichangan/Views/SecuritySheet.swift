import SwiftUI

struct SecuritySheet: View {
    @EnvironmentObject private var model: AppModel
    @State private var code = ""

    private var canSubmit: Bool {
        code.count == 6 && !model.securityBusy
    }

    var body: some View {
        ZStack {
            DS.canvas.ignoresSafeArea()
            VStack(spacing: 16) {
                Capsule()
                    .fill(DS.separator)
                    .frame(width: 40, height: 5)
                    .padding(.top, 10)
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundColor(DS.accent)
                    .frame(width: 58, height: 58)
                    .background(DS.fillBlue)
                    .clipShape(Circle())
                VStack(spacing: 6) {
                    Text("账户安全验证")
                        .font(.system(size: 21, weight: .bold))
                        .foregroundColor(DS.ink)
                    Text(model.securityMessage.isEmpty ? "存在账户安全风险，请完成短信验证后继续原指令" : model.securityMessage)
                        .font(.system(size: 13))
                        .foregroundColor(DS.muted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 24)

                HStack(spacing: 8) {
                    TextField("6 位短信验证码", text: $code)
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(DS.ink)
                        .padding(.horizontal, 14)
                        .frame(height: 50)
                        .background(DS.cardAlt)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .onChange(of: code) { newValue in
                            code = String(newValue.filter { $0.isNumber }.prefix(6))
                        }
                    Button {
                        model.sendSecurityCode()
                    } label: {
                        Group {
                            if model.securityBusy {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: DS.accent))
                            } else {
                                Text(model.securityCooldown > 0 ? "重发 \(model.securityCooldown)s" : "发送验证码")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(model.securityCooldown > 0 ? DS.muted : DS.accent)
                            }
                        }
                        .frame(width: 112, height: 50)
                        .background(DS.fillBlue)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(model.securityBusy || model.securityCooldown > 0)
                }
                .padding(.horizontal, 22)

                PrimaryButton(title: "提交验证", loading: model.securityBusy, enabled: canSubmit) {
                    model.submitSecurityAuth(code)
                }
                .padding(.horizontal, 22)

                Button {
                    model.dismissSecuritySheet()
                } label: {
                    Text("取消")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(DS.muted)
                }
                .buttonStyle(.plain)
                .padding(.bottom, 14)
            }
        }
        .onAppear {
            code = ""
        }
    }
}
