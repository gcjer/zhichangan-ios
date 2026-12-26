import SwiftUI
import UIKit

struct LoginView: View {
    @EnvironmentObject private var model: AppModel
    @State private var phone = ""
    @State private var code = ""
    @State private var tokenText = ""
    @State private var mode = 0

    private var canSendCode: Bool {
        !model.sendingCode && model.loginCooldown == 0 && !model.loggingIn &&
            phone.count == 11 && phone.first == "1"
    }

    private var canLogin: Bool {
        if model.loggingIn { return false }
        if mode == 1 { return tokenText.trimmingCharacters(in: .whitespacesAndNewlines).count >= 20 }
        return phone.count == 11 && code.count == 6
    }

    var body: some View {
        ZStack {
            DS.canvas.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    hero
                    VStack(alignment: .leading, spacing: 16) {
                        Picker("登录方式", selection: $mode) {
                            Text("短信登录").tag(0)
                            Text("Token 登录").tag(1)
                        }
                        .pickerStyle(.segmented)

                        if mode == 0 {
                            smsForm
                        } else {
                            tokenForm
                        }

                        if let error = model.loginError, !error.isEmpty {
                            Text(error)
                                .font(.system(size: 13))
                                .foregroundColor(DS.danger)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        PrimaryButton(
                            title: "登录",
                            loading: model.loggingIn,
                            enabled: canLogin
                        ) {
                            dismissKeyboard()
                            if mode == 1 {
                                model.loginWithToken(tokenText)
                            } else {
                                model.login(phoneInput: phone, codeInput: code)
                            }
                        }

                        Button {
                            dismissKeyboard()
                            model.enterDemoMode()
                        } label: {
                            Text("先看看演示模式")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(DS.accent)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                        }
                        .buttonStyle(.plain)

                        Text(mode == 1 ? "登录凭据仅加密保存在本机钥匙串" : "请使用长安汽车账号绑定的手机号登录")
                            .font(.system(size: 12))
                            .foregroundColor(DS.muted)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .padding(20)
                    .background(DS.card)
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 28)
                }
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .onAppear {
            if phone.isEmpty && model.mobile.count == 11 {
                phone = model.mobile
            }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("智长安")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundColor(DS.ink)
                    Text("登录后查看车况，远程管理爱车")
                        .font(.system(size: 14))
                        .foregroundColor(DS.inkSoft)
                }
                Spacer()
            }
            Image("CarHero")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .frame(height: 140)
        }
        .padding(.horizontal, 24)
        .padding(.top, 28)
        .padding(.bottom, 12)
    }

    private var smsForm: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("请输入 11 位手机号", text: $phone)
                .keyboardType(.numberPad)
                .textContentType(.telephoneNumber)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(DS.ink)
                .padding(.horizontal, 14)
                .frame(height: 50)
                .background(DS.cardAlt)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .onChange(of: phone) { newValue in
                    phone = String(newValue.filter { $0.isNumber }.prefix(11))
                }

            HStack(spacing: 8) {
                TextField("6 位验证码", text: $code)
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
                    dismissKeyboard()
                    model.sendLoginCode(phone)
                } label: {
                    Group {
                        if model.sendingCode {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: DS.accent))
                        } else {
                            Text(model.loginCooldown > 0 ? "重发 \(model.loginCooldown)s" : "获取验证码")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(canSendCode ? DS.accent : DS.muted)
                        }
                    }
                    .frame(width: 112, height: 50)
                    .background(DS.fillBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(!canSendCode)
            }
        }
    }

    private var tokenForm: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("粘贴官方 App 的 Token")
                .font(.system(size: 13))
                .foregroundColor(DS.muted)
            ZStack(alignment: .topLeading) {
                if tokenText.isEmpty {
                    Text("access_token / refresh_token 或完整 JSON")
                        .font(.system(size: 13))
                        .foregroundColor(DS.faint)
                        .padding(.top, 10)
                        .padding(.leading, 10)
                }
                TextEditor(text: $tokenText)
                    .font(.system(size: 13))
                    .foregroundColor(DS.ink)
                    .frame(height: 96)
                    .scrollContentBackground(.hidden)
                    .padding(4)
            }
            .background(DS.cardAlt)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            HStack(spacing: 8) {
                Button {
                    if let text = UIPasteboard.general.string {
                        tokenText = text
                    }
                } label: {
                    Text("从剪贴板粘贴")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(DS.ink)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(DS.cardAlt)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                if !tokenText.isEmpty {
                    Button {
                        tokenText = ""
                    } label: {
                        Text("清空")
                            .font(.system(size: 13))
                            .foregroundColor(DS.muted)
                            .frame(width: 64, height: 44)
                            .background(DS.cardAlt)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
