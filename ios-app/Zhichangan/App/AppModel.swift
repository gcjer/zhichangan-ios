import Foundation
import UIKit

@MainActor
final class AppModel: ObservableObject {
    @Published var token = ""
    @Published var refreshToken = ""
    @Published var mobile = ""

    @Published var cars: [CarInfo] = []
    @Published var selectedCar: CarInfo?
    @Published var status: CarStatus?

    @Published var loadingCars = false
    @Published var loadingStatus = false
    @Published var refreshingLatest = false
    @Published var error: String?

    @Published var loginError: String?
    @Published var sendingCode = false
    @Published var loggingIn = false
    @Published var loginCooldown = 0

    @Published var controlBusy = false
    @Published var optimisticLocked: Bool?
    @Published var controlStatusText = "等待操作"
    @Published var controlLevel: ControlLevel = .neutral
    @Published var logs: [ControlLog] = []

    @Published var pin = ""
    @Published var showPinSheet = false
    @Published var showACSheet = false
    @Published var showSecuritySheet = false
    @Published var securityMessage = ""
    @Published var securityBusy = false
    @Published var securityCooldown = 0

    @Published var selectedTab = 0
    @Published var toastMessage: String?
    @Published var acTemp = 24
    @Published var acWind = 3
    @Published var acBusy = false

    private let api = ApiClient.shared
    private let keychain = KeychainStore.shared
    private let defaults = UserDefaults.standard

    private var deviceId = ""
    private var expiresAt: Double = 0
    private var pendingControl: PendingControl?
    private var pendingAfterAuth: PendingControl?
    private var loginCooldownUntil: Date?
    private var securityCooldownUntil: Date?
    private var cooldownTask: Task<Void, Never>?
    private var toastTask: Task<Void, Never>?
    private var refreshInFlight = false

    var isLoggedIn: Bool { !token.isEmpty }
    var isDemo: Bool { token == "demo" }
    var pinReady: Bool { pin.count == 6 }

    init() {
        if let saved = defaults.string(forKey: "device_id"), !saved.isEmpty {
            deviceId = saved
        } else {
            let generated = UUID().uuidString
            deviceId = generated
            defaults.set(generated, forKey: "device_id")
        }
        token = keychain.get("token")
        refreshToken = keychain.get("refresh_token")
        mobile = keychain.get("mobile")
        pin = keychain.get("pin")
        expiresAt = defaults.double(forKey: "expires_at")
        let savedTemp = defaults.integer(forKey: "ac_temp")
        acTemp = savedTemp == 0 ? 24 : min(30, max(16, savedTemp))
        acWind = 3

        Task { [weak self] in
            guard let self = self else { return }
            if self.token == "demo" {
                self.loadDemo()
            } else if !self.token.isEmpty {
                await self.loadCars()
            }
        }
    }

    // MARK: - 登录

    func sendLoginCode(_ phoneInput: String) {
        let phone = phoneInput.filter { $0.isNumber }
        guard isValidPhone(phone) else {
            loginError = "请输入正确的 11 位手机号"
            return
        }
        if sendingCode || loginCooldown > 0 { return }
        sendingCode = true
        loginError = nil
        Task {
            do {
                try await api.sendLoginSms(phone: phone)
                startLoginCooldown(60)
            } catch {
                loginError = friendly(error)
            }
            sendingCode = false
        }
    }

    func login(phoneInput: String, codeInput: String) {
        let phone = phoneInput.filter { $0.isNumber }
        let code = codeInput.filter { $0.isNumber }
        guard isValidPhone(phone) else {
            loginError = "请输入正确的 11 位手机号"
            return
        }
        guard code.count == 6 else {
            loginError = "请输入 6 位短信验证码"
            return
        }
        if loggingIn { return }
        loggingIn = true
        loginError = nil
        Task {
            do {
                let result = try await api.loginByCode(phone: phone, code: code)
                saveSession(result, mobile: phone)
                await loadCars()
            } catch {
                loginError = friendly(error)
            }
            loggingIn = false
        }
    }

    func loginWithToken(_ input: String) {
        let raw = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.isEmpty {
            loginError = "请粘贴 access_token 或 refresh_token"
            return
        }
        var access = ""
        var refresh = ""
        if raw.hasPrefix("{") {
            if let data = raw.data(using: .utf8),
               let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                access = jsonString(object, "access_token")
                if access.isEmpty { access = jsonString(object, "token") }
                refresh = jsonString(object, "refresh_token")
                if refresh.isEmpty { refresh = jsonString(object, "refresh") }
            }
        }
        if access.isEmpty && refresh.isEmpty {
            let accessMatch = firstMatch("(?:access_token|token)\\s*[=:]\\s*([A-Za-z0-9_-]{20,})", in: raw)
            let refreshMatch = firstMatch("refresh_token\\s*[=:]\\s*([A-Za-z0-9_-]{20,})", in: raw)
            if accessMatch != nil || refreshMatch != nil {
                access = accessMatch ?? ""
                refresh = refreshMatch ?? ""
            } else if raw.range(of: "^[A-Za-z0-9_-]{20,200}$", options: .regularExpression) != nil {
                access = raw
            }
        }
        if access.isEmpty && refresh.isEmpty {
            loginError = "无法识别 Token，请粘贴 access_token、refresh_token 或完整 JSON"
            return
        }
        if loggingIn { return }
        loggingIn = true
        loginError = nil
        Task {
            do {
                var acc = access
                var ref = refresh
                var expiresIn: Double = 7200
                if acc.isEmpty && !ref.isEmpty {
                    let refreshed = try await api.refreshAccessToken(ref)
                    acc = refreshed.accessToken
                    ref = refreshed.refreshToken.isEmpty ? ref : refreshed.refreshToken
                    expiresIn = refreshed.expiresIn
                }
                if acc.isEmpty { throw ApiError(code: -1, message: "换取 Token 失败") }
                token = acc
                refreshToken = ref
                mobile = mobile.isEmpty ? "" : mobile
                saveSession(LoginResult(accessToken: acc, refreshToken: ref, expiresIn: expiresIn), mobile: mobile)
                do {
                    let list = try await api.getCars(token: acc)
                    if list.isEmpty {
                        throw ApiError(code: -1, message: "Token 可用，但该账号未查询到绑定车辆")
                    }
                } catch {
                    if !ref.isEmpty {
                        let refreshed = try await api.refreshAccessToken(ref)
                        token = refreshed.accessToken
                        refreshToken = refreshed.refreshToken.isEmpty ? ref : refreshed.refreshToken
                        saveSession(refreshed, mobile: mobile)
                        let list = try await api.getCars(token: token)
                        if list.isEmpty {
                            throw ApiError(code: -1, message: "Token 可用，但该账号未查询到绑定车辆")
                        }
                    } else {
                        throw error
                    }
                }
                await loadCars()
            } catch {
                clearSession()
                loginError = "登录失败：" + friendly(error)
            }
            loggingIn = false
        }
    }

    func enterDemoMode() {
        token = "demo"
        refreshToken = ""
        mobile = "13800138000"
        expiresAt = Date().addingTimeInterval(86400).timeIntervalSince1970
        keychain.remove("token")
        keychain.remove("refresh_token")
        loadDemo()
        showToast("已进入演示模式")
    }

    func logout() {
        clearSession()
        loginError = nil
        selectedTab = 0
        showToast("已退出登录")
    }

    private func saveSession(_ result: LoginResult, mobile: String) {
        token = result.accessToken
        refreshToken = result.refreshToken
        self.mobile = mobile
        expiresAt = Date().timeIntervalSince1970 + max(60, result.expiresIn)
        keychain.set(token, for: "token")
        keychain.set(refreshToken, for: "refresh_token")
        keychain.set(mobile, for: "mobile")
        defaults.set(expiresAt, forKey: "expires_at")
    }

    private func clearSession() {
        token = ""
        refreshToken = ""
        mobile = ""
        expiresAt = 0
        cars = []
        selectedCar = nil
        status = nil
        error = nil
        optimisticLocked = nil
        pin = ""
        logs = []
        controlStatusText = "等待操作"
        controlLevel = .neutral
        keychain.remove("token")
        keychain.remove("refresh_token")
        keychain.remove("mobile")
        keychain.remove("pin")
        defaults.removeObject(forKey: "expires_at")
    }

    private func sessionExpired() {
        clearSession()
        loginError = "登录已过期，请重新登录"
    }

    private func ensureTokenValid(force: Bool = false) async -> Bool {
        if isDemo { return true }
        if token.isEmpty { return false }
        if !force && expiresAt > Date().timeIntervalSince1970 + 300 { return true }
        if refreshToken.isEmpty { return false }
        if refreshInFlight { return false }
        refreshInFlight = true
        defer { refreshInFlight = false }
        do {
            let result = try await api.refreshAccessToken(refreshToken)
            saveSession(result, mobile: mobile)
            return true
        } catch {
            return false
        }
    }

    // MARK: - 车辆 / 车况

    func loadCars() async {
        if token.isEmpty { return }
        if isDemo {
            loadDemo()
            return
        }
        if loadingCars { return }
        loadingCars = true
        error = nil
        defer { loadingCars = false }
        do {
            if !(await ensureTokenValid()) {
                sessionExpired()
                return
            }
            let list = try await api.getCars(token: token)
            cars = list
            if list.isEmpty {
                selectedCar = nil
                status = nil
                error = "当前账号下没有车辆"
                return
            }
            let savedId = defaults.string(forKey: "selected_car_id") ?? ""
            let car = list.first(where: { $0.carId == savedId }) ?? list[0]
            selectedCar = car
            defaults.set(car.carId, forKey: "selected_car_id")
            await loadStatus(for: car)
        } catch {
            if isAuthExpired(error) {
                sessionExpired()
            } else {
                self.error = friendly(error)
            }
        }
    }

    func selectCar(_ car: CarInfo) {
        if selectedCar?.carId == car.carId { return }
        selectedCar = car
        defaults.set(car.carId, forKey: "selected_car_id")
        Task { await loadStatus(for: car) }
    }

    func loadStatus() async {
        guard let car = selectedCar else { return }
        if token.isEmpty { return }
        if isDemo {
            status = CarStatus.demo()
            return
        }
        await loadStatus(for: car)
    }

    private func loadStatus(for car: CarInfo) async {
        if loadingStatus { return }
        loadingStatus = true
        defer { loadingStatus = false }
        do {
            if !(await ensureTokenValid()) {
                sessionExpired()
                return
            }
            status = try await api.getCarStatus(token: token, carId: car.carId)
            error = nil
        } catch {
            if isAuthExpired(error) {
                sessionExpired()
            } else {
                self.error = friendly(error)
            }
        }
    }

    func autoRefreshStatus() async {
        guard let car = selectedCar else { return }
        if token.isEmpty || isDemo { return }
        if loadingStatus || refreshingLatest || controlBusy { return }
        await loadStatus(for: car)
    }

    func refreshLatestStatus() {
        if refreshingLatest || loadingStatus || controlBusy { return }
        guard let car = selectedCar else {
            Task { await loadCars() }
            return
        }
        if isDemo {
            status = CarStatus.demo()
            showToast("已刷新演示车况")
            return
        }
        if token.isEmpty { return }
        if !pinReady {
            pendingControl = PendingControl(cmd: "UpCarCondition", label: "获取最新车况")
            showPinSheet = true
            return
        }
        refreshingLatest = true
        error = nil
        showToast("正在唤醒车辆上报最新车况…")
        Task {
            defer { refreshingLatest = false }
            do {
                if !(await ensureTokenValid()) {
                    sessionExpired()
                    return
                }
                let result = try await api.controlAndWait(
                    token: token,
                    carId: car.carId,
                    pin: pin,
                    cmd: "UpCarCondition",
                    extras: [:]
                )
                if result == .completed {
                    showToast("车辆已上报，正在更新车况…")
                    try? await Task.sleep(nanoseconds: 1_200_000_000)
                } else {
                    showToast("已下发刷新指令，正在读取车况…")
                }
                await loadStatus(for: car)
            } catch let apiError as ApiError {
                if apiError.code == 1004 {
                    pendingAfterAuth = PendingControl(cmd: "UpCarCondition", label: "获取最新车况")
                    securityMessage = apiError.message
                    showSecuritySheet = true
                } else if apiError.code == 21 {
                    clearPin()
                    pendingControl = PendingControl(cmd: "UpCarCondition", label: "获取最新车况")
                    showPinSheet = true
                    showToast("控车码错误，请重新输入")
                } else if apiError.code == 5 {
                    showToast("未设置控车码，仅读取已保存车况")
                    await loadStatus(for: car)
                } else if isAuthExpired(apiError) {
                    sessionExpired()
                } else {
                    showToast("唤醒失败：\(apiError.message)，显示已保存车况")
                    await loadStatus(for: car)
                }
            } catch {
                showToast("获取最新车况失败：\(friendly(error))")
                await loadStatus(for: car)
            }
        }
    }

    private func scheduleDelayedRefresh() {
        Task {
            try? await Task.sleep(nanoseconds: 6_000_000_000)
            if selectedTab == 0 || selectedTab == 2 {
                await loadStatus()
            }
        }
    }

    // MARK: - 控车

    func triggerControl(_ cmd: String, label: String, extras: [String: String] = [:]) {
        if cmd == "LockDoor" || cmd == "UnLockDoor" {
            optimisticLocked = cmd == "LockDoor"
        }
        if controlBusy {
            showToast("正在执行中，请稍候")
            return
        }
        guard selectedCar != nil else {
            showToast("请先选择车辆")
            return
        }
        if !pinReady {
            pendingControl = PendingControl(cmd: cmd, label: label, extras: extras)
            showPinSheet = true
            return
        }
        Task { await executeControl(cmd: cmd, label: label, extras: extras) }
    }

    private func executeControl(cmd: String, label: String, extras: [String: String]) async {
        if controlBusy { return }
        guard let car = selectedCar else { return }
        controlBusy = true
        controlStatusText = "正在发送：\(label)…"
        controlLevel = .pending
        addLog(label: label, detail: "发送中", level: .pending)
        defer { controlBusy = false }

        if isDemo {
            try? await Task.sleep(nanoseconds: 700_000_000)
            if cmd == "LockDoor" || cmd == "UnLockDoor" {
                if var current = status {
                    current.applyDemoLock(locked: cmd == "LockDoor")
                    status = current
                }
            }
            controlStatusText = "执行成功：\(label)"
            controlLevel = .success
            addLog(label: label, detail: "成功", level: .success)
            showToast("\(label) 执行成功")
            return
        }

        do {
            if !(await ensureTokenValid()) {
                sessionExpired()
                return
            }
            var allExtras = CommandCatalog.extras(cmd)
            for (key, value) in extras { allExtras[key] = value }
            let result = try await api.controlAndWait(
                token: token,
                carId: car.carId,
                pin: pin,
                cmd: cmd,
                extras: allExtras
            )
            if result == .completed {
                if cmd == "LockDoor" || cmd == "UnLockDoor" {
                    optimisticLocked = cmd == "LockDoor"
                }
                controlStatusText = "执行成功：\(label)"
                controlLevel = .success
                addLog(label: label, detail: "成功", level: .success)
                showToast("\(label) 执行成功")
            } else {
                if cmd == "LockDoor" || cmd == "UnLockDoor" {
                    optimisticLocked = cmd == "LockDoor"
                }
                controlStatusText = "\(label) 已下发，未收到车端确认"
                controlLevel = .pending
                addLog(label: label, detail: "已下发 · 状态待确认", level: .pending)
                showToast("\(label) 已下发，车端回执未确认")
            }
            await loadStatus(for: car)
            scheduleDelayedRefresh()
        } catch let apiError as ApiError {
            if apiError.code == 1004 {
                pendingAfterAuth = PendingControl(cmd: cmd, label: label, extras: extras)
                securityMessage = apiError.message
                showSecuritySheet = true
                showToast("需要账户安全验证")
            } else if apiError.code == 21 {
                clearPin()
                pendingControl = PendingControl(cmd: cmd, label: label, extras: extras)
                showPinSheet = true
                showToast("控车码错误，请重新输入")
            } else if isAuthExpired(apiError) {
                sessionExpired()
            } else {
                optimisticLocked = nil
                controlStatusText = "执行失败：\(label)"
                controlLevel = .error
                addLog(label: label, detail: apiError.message, level: .error)
                showToast("\(label) 失败：\(apiError.message)")
            }
        } catch {
            optimisticLocked = nil
            let message = friendly(error)
            controlStatusText = "执行失败：\(label)"
            controlLevel = .error
            addLog(label: label, detail: message, level: .error)
            showToast("\(label) 失败：\(message)")
        }
    }

    // MARK: - PIN / 安全验证

    func requestPinSheet() {
        pendingControl = nil
        showPinSheet = true
    }

    func dismissPinSheet() {
        showPinSheet = false
        pendingControl = nil
    }

    func submitPin(_ value: String) {
        let digits = value.filter { $0.isNumber }
        guard digits.count == 6 else { return }
        pin = digits
        keychain.set(pin, for: "pin")
        showPinSheet = false
        let pending = pendingControl
        pendingControl = nil
        if let pending = pending {
            if pending.cmd == "UpCarCondition" {
                refreshLatestStatus()
            } else {
                Task { await executeControl(cmd: pending.cmd, label: pending.label, extras: pending.extras) }
            }
        }
    }

    func clearSavedPin() {
        clearPin()
        pendingControl = nil
        showToast("已清除保存的控车码")
    }

    private func clearPin() {
        pin = ""
        keychain.remove("pin")
    }

    func sendSecurityCode() {
        if securityBusy || securityCooldown > 0 { return }
        securityBusy = true
        Task {
            do {
                try await api.sendSecuritySms(token: token, deviceId: deviceId)
                startSecurityCooldown(60)
                securityMessage = "验证码已发送，请查看手机短信"
            } catch {
                securityMessage = friendly(error)
            }
            securityBusy = false
        }
    }

    func submitSecurityAuth(_ codeInput: String) {
        let code = codeInput.filter { $0.isNumber }
        guard code.count == 6 else {
            securityMessage = "请输入 6 位短信验证码"
            return
        }
        guard let car = selectedCar else { return }
        if securityBusy { return }
        securityBusy = true
        Task {
            do {
                try await api.submitSecurityAuth(token: token, carId: car.carId, authCode: code, deviceId: deviceId)
                showSecuritySheet = false
                securityMessage = ""
                let pending = pendingAfterAuth
                pendingAfterAuth = nil
                if let pending = pending {
                    if pending.cmd == "UpCarCondition" {
                        refreshLatestStatus()
                    } else {
                        await executeControl(cmd: pending.cmd, label: pending.label, extras: pending.extras)
                    }
                }
            } catch {
                securityMessage = friendly(error)
            }
            securityBusy = false
        }
    }

    func dismissSecuritySheet() {
        showSecuritySheet = false
        pendingAfterAuth = nil
    }

    // MARK: - 空调 / 其他

    func openACSheet() {
        showACSheet = true
    }

    func dismissACSheet() {
        showACSheet = false
    }

    func setAC(temp: Int, wind: Int) {
        acTemp = min(30, max(16, temp))
        acWind = min(7, max(1, wind))
        defaults.set(acTemp, forKey: "ac_temp")
    }

    func toggleAc(on: Bool) {
        showACSheet = false
        let cmd = on ? "openAir" : "closeAir"
        let label = on ? "开启空调" : "关闭空调"
        var extras: [String: String] = [:]
        if on {
            extras = [
                "temperature": "\(acTemp)",
                "windPower": "\(acWind)",
                "airModel": "0"
            ]
        }
        triggerControl(cmd, label: label, extras: extras)
    }

    func showToast(_ message: String) {
        toastMessage = message
        toastTask?.cancel()
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 1_900_000_000)
            if !Task.isCancelled {
                toastMessage = nil
            }
        }
    }

    private func addLog(label: String, detail: String, level: ControlLevel) {
        logs.insert(ControlLog(label: label, detail: detail, level: level), at: 0)
        if logs.count > 40 { logs.removeLast(logs.count - 40) }
    }

    // MARK: - 演示数据

    private func loadDemo() {
        let car = CarInfo(
            carId: "demo-car",
            carName: "逸动 PLUS",
            confName: "尊贵型",
            seriesName: "逸动PLUS",
            vin: "LS5A3DKE0NA000000",
            plateNumber: "浙E·D12345",
            deviceStatus: 1,
            isNev: 0
        )
        cars = [car]
        selectedCar = car
        status = CarStatus.demo()
        error = nil
        loadingCars = false
        loadingStatus = false
    }

    // MARK: - 倒计时 / 工具

    private func isValidPhone(_ phone: String) -> Bool {
        phone.count == 11 && phone.first == "1" && phone.allSatisfy { $0.isNumber }
    }

    private func firstMatch(_ pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let ns = text as NSString
        guard let match = regex.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)),
              match.numberOfRanges > 1 else { return nil }
        let range = match.range(at: 1)
        return range.location == NSNotFound ? nil : ns.substring(with: range)
    }

    private func startLoginCooldown(_ seconds: Int) {
        loginCooldownUntil = Date().addingTimeInterval(Double(seconds))
        syncCooldowns()
        startCooldownTicker()
    }

    private func startSecurityCooldown(_ seconds: Int) {
        securityCooldownUntil = Date().addingTimeInterval(Double(seconds))
        syncCooldowns()
        startCooldownTicker()
    }

    private func syncCooldowns() {
        let now = Date()
        if let until = loginCooldownUntil {
            loginCooldown = max(0, Int(ceil(until.timeIntervalSince(now))))
        } else {
            loginCooldown = 0
        }
        if let until = securityCooldownUntil {
            securityCooldown = max(0, Int(ceil(until.timeIntervalSince(now))))
        } else {
            securityCooldown = 0
        }
    }

    private func startCooldownTicker() {
        if cooldownTask != nil { return }
        cooldownTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard let self = self else { return }
                self.syncCooldowns()
                if self.loginCooldown == 0 && self.securityCooldown == 0 { break }
            }
            self?.cooldownTask = nil
        }
    }

    private func friendly(_ error: Error) -> String {
        if let apiError = error as? ApiError {
            return apiError.message
        }
        return error.localizedDescription
    }

    private func isAuthExpired(_ error: Error) -> Bool {
        guard let apiError = error as? ApiError else { return false }
        if apiError.code == 101 || apiError.code == 4003 || apiError.code == 401 {
            return true
        }
        let message = apiError.message.lowercased()
        return message.contains("token") &&
            (message.contains("过期") || message.contains("失效") || message.contains("invalid") || message.contains("expired"))
    }
}
