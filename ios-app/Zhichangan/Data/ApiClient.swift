import Foundation

final class ApiClient {
    static let shared = ApiClient()

    private let incall = "https://incallapi.changan.com.cn"
    private let miov = "https://m.iov.changan.com.cn"
    private let defaultUA = "okhttp/4.12.0"
    private let refreshClientV1 = "2c918082632162010163388048d60158"
    private let refreshClientV3 = "2c91808265d0d90d0165e6c769fd0608"

    private init() {}

    private struct RawResponse {
        let data: Data
        let headers: [AnyHashable: Any]
        let text: String
    }

    private func enc(_ value: String) -> String {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&+=?#")
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }

    private func form(_ pairs: [(String, String)]) -> String {
        pairs.map { "\(enc($0.0))=\(enc($0.1))" }.joined(separator: "&")
    }

    private func rawRequest(
        _ url: String,
        method: String = "GET",
        formBody: String? = nil,
        jsonBody: String? = nil,
        headers: [String: String] = [:],
        userAgent: String? = nil
    ) async throws -> RawResponse {
        guard let target = URL(string: url) else {
            throw ApiError(code: -1, message: "请求地址无效")
        }
        var request = URLRequest(url: target)
        request.httpMethod = method
        request.timeoutInterval = 25
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        request.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        request.setValue("inCall", forHTTPHeaderField: "vcs-app-id")
        request.setValue("cn.com.changan.cvim", forHTTPHeaderField: "X-Requested-With")
        request.setValue("json", forHTTPHeaderField: "response-form")
        request.setValue(userAgent ?? defaultUA, forHTTPHeaderField: "User-Agent")
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }
        if let jsonBody = jsonBody {
            request.httpBody = Data(jsonBody.utf8)
            request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        } else if let formBody = formBody {
            request.httpBody = Data(formBody.utf8)
            request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        }
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let http = response as? HTTPURLResponse
            let text = String(data: data, encoding: .utf8) ?? ""
            if let http = http, !(200..<300).contains(http.statusCode) {
                let message = extractMessage(text) ?? "网络异常（\(http.statusCode)）"
                throw ApiError(code: http.statusCode, message: message)
            }
            return RawResponse(data: data, headers: http?.allHeaderFields ?? [:], text: text)
        } catch let error as ApiError {
            throw error
        } catch let error as URLError {
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost:
                throw ApiError(code: -2, message: "网络不可用，请检查网络连接")
            case .timedOut:
                throw ApiError(code: -2, message: "网络请求超时，请稍后重试")
            default:
                throw ApiError(code: -2, message: "网络请求失败：\(error.localizedDescription)")
            }
        } catch {
            throw ApiError(code: -2, message: error.localizedDescription)
        }
    }

    private func extractMessage(_ text: String) -> String? {
        guard let data = text.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        let msg = jsonString(object, "msg")
        if !msg.isEmpty { return msg }
        let message = jsonString(object, "message")
        return message.isEmpty ? nil : message
    }

    private func parseObject(_ text: String) throws -> [String: Any] {
        guard !text.isEmpty else {
            throw ApiError(code: -1, message: "服务返回为空")
        }
        guard let data = text.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ApiError(code: -1, message: "服务响应异常")
        }
        return object
    }

    private func isOk(_ object: [String: Any]) -> Bool {
        if let success = object["success"] as? Bool {
            return success
        }
        if let success = object["success"] as? NSNumber {
            return success.boolValue
        }
        let code = jsonInt(object, "code", -1)
        return code == 0 || code == 200
    }

    private func requireOk(_ object: [String: Any]) throws -> [String: Any] {
        if isOk(object) { return object }
        let code = jsonInt(object, "code", -1)
        var message = jsonString(object, "msg")
        if message.isEmpty { message = jsonString(object, "message") }
        if message.isEmpty { message = "请求失败（\(code)）" }
        throw ApiError(code: code, message: message)
    }

    // MARK: - 登录 / 令牌

    func sendLoginSms(phone: String) async throws {
        let body = form([("phone", phone)])
        let response = try await rawRequest("\(incall)/api/sms/sendAuthcode", method: "POST", formBody: body)
        let object = try parseObject(response.text)
        _ = try requireOk(object)
    }

    func loginByCode(phone: String, code: String) async throws -> LoginResult {
        let body = form([("mobile", phone), ("vercode", code)])
        let response = try await rawRequest("\(incall)/app2/api/oauth2login/token/stageOne", method: "POST", formBody: body)
        let object = try requireOk(try parseObject(response.text))
        guard let data = object["data"] as? [String: Any] else {
            throw ApiError(code: -1, message: "登录响应异常")
        }
        let token = jsonString(data, "access_token")
        if token.isEmpty {
            let msg = jsonString(data, "msg")
            throw ApiError(code: -1, message: msg.isEmpty ? "登录失败" : msg)
        }
        return LoginResult(
            accessToken: token,
            refreshToken: jsonString(data, "refresh_token"),
            expiresIn: jsonDouble(data, "expires_in", 7200) ?? 7200
        )
    }

    func refreshAccessToken(_ refreshToken: String) async throws -> LoginResult {
        let v1 = "\(miov)/cac/api/v1/oauth2/refresh_token?client_id=\(refreshClientV1)&refresh_token=\(enc(refreshToken))"
        do {
            return try await refreshRequest(v1)
        } catch {
            let v3 = "\(miov)/cac/api/v3/oauth2/refresh_token?client_id=\(refreshClientV3)&refresh_token=\(enc(refreshToken))"
            return try await refreshRequest(v3)
        }
    }

    private func refreshRequest(_ url: String) async throws -> LoginResult {
        let response = try await rawRequest(url)
        let object = try parseObject(response.text)
        let token = jsonString(object, "access_token")
        let status = jsonString(object, "status_code")
        let code = jsonInt(object, "code", 0)
        if token.isEmpty || (!status.isEmpty && status != "0" && status != "200") || (code != 0 && code != 200 && code != -1) {
            var message = jsonString(object, "message")
            if message.isEmpty { message = jsonString(object, "msg") }
            if message.isEmpty { message = "刷新登录失败" }
            throw ApiError(code: code == 0 ? -1 : code, message: message)
        }
        return LoginResult(
            accessToken: token,
            refreshToken: {
                let r = jsonString(object, "refresh_token")
                return r.isEmpty ? refreshTokenFallback(url) : r
            }(),
            expiresIn: jsonDouble(object, "expires_in", 7200) ?? 7200
        )
    }

    private func refreshTokenFallback(_ url: String) -> String {
        guard let components = URLComponents(string: url),
              let value = components.queryItems?.first(where: { $0.name == "refresh_token" })?.value else {
            return ""
        }
        return value
    }

    // MARK: - 车辆 / 车况

    func getCars(token: String) async throws -> [CarInfo] {
        let url = "\(incall)/app2/api/user/cars?type=0&token=\(enc(token))"
        let response = try await rawRequest(url)
        let object = try requireOk(try parseObject(response.text))
        let array = object["data"] as? [[String: Any]] ?? []
        return array.map { CarInfo.from($0) }
    }

    func getCarStatus(token: String, carId: String) async throws -> CarStatus {
        let url = "\(incall)/app2/api/car/data?carId=\(enc(carId))&ErrorAutoProjectile=false&toast=false&keys=*&isNev=0&token=\(enc(token))"
        let response = try await rawRequest(url, method: "POST")
        let object = try requireOk(try parseObject(response.text))
        guard let data = object["data"] as? [String: Any] else {
            throw ApiError(code: -1, message: "车况响应异常")
        }
        return CarStatus.from(data)
    }

    // MARK: - v3 控车

    private func createPinVerifyCode(token: String) async throws -> String {
        let response = try await rawRequest(
            "\(incall)/app2/api/control/createPinVerifyCode",
            method: "POST",
            formBody: form([("token", token)])
        )
        let object = try requireOk(try parseObject(response.text))
        let value = jsonString(object, "data")
        if value.isEmpty {
            throw ApiError(code: -1, message: "获取 PIN 校验码失败")
        }
        return value
    }

    private func getV2SecurityKey(token: String, carId: String) async throws -> String {
        let url = "\(incall)/app2/api/v2/security/key?carId=\(enc(carId))&moblie=&token=\(enc(token))"
        let response = try await rawRequest(url)
        let object = try requireOk(try parseObject(response.text))
        let value = jsonString(object, "data")
        if value.isEmpty {
            throw ApiError(code: -1, message: "获取控车公钥失败")
        }
        return value
    }

    private func executeV3(
        token: String,
        carId: String,
        pin: String,
        cmd: String,
        extras: [String: String]
    ) async throws -> [String: Any] {
        let pinVerifyCode = try await createPinVerifyCode(token: token)
        let publicKey = try await getV2SecurityKey(token: token, carId: carId)
        let payload: [String: Any] = [
            "pinVerifyCode": pinVerifyCode,
            "cmd": cmd,
            "type": cmd,
            "pin": pin,
            "wifiPassword": ""
        ]
        guard let payloadData = try? JSONSerialization.data(withJSONObject: payload, options: []),
              let payloadText = String(data: payloadData, encoding: .utf8) else {
            throw ApiError(code: -1, message: "控车数据序列化失败")
        }
        let encrypted = try RsaCrypto.encryptOAEP(payloadText, publicKeyBase64: publicKey)
        var pairs: [(String, String)] = [
            ("carId", carId),
            ("token", token),
            ("isNev", "0"),
            ("s", encrypted)
        ]
        for (key, value) in extras {
            pairs.append((key, value))
        }
        let response = try await rawRequest(
            "\(incall)/app2/api/v3/control/execute",
            method: "POST",
            formBody: form(pairs)
        )
        let object = try parseObject(response.text)
        if !isOk(object) {
            let code = jsonInt(object, "code", -1)
            var message = jsonString(object, "msg")
            if message.isEmpty { message = jsonString(object, "message") }
            if message.isEmpty { message = "指令发送失败" }
            throw ApiError(code: code, message: message)
        }
        return object
    }

    private func getControlInfo(token: String, carId: String, taskId: String) async throws -> [String: Any] {
        let body = form([
            ("token", token),
            ("carId", carId),
            ("id", taskId),
            ("isNev", "0")
        ])
        let response = try await rawRequest(
            "\(incall)/api/car/getControlInfo",
            method: "POST",
            formBody: body
        )
        return try parseObject(response.text)
    }

    func controlAndWait(
        token: String,
        carId: String,
        pin: String,
        cmd: String,
        extras: [String: String]
    ) async throws -> ControlResult {
        let object = try await executeV3(token: token, carId: carId, pin: pin, cmd: cmd, extras: extras)
        let data = object["data"] as? [String: Any] ?? [:]
        var taskId = jsonString(data, "taskId")
        if taskId.isEmpty { taskId = jsonString(data, "requestId") }
        if taskId.isEmpty { return .sentUnconfirmed }

        for _ in 0..<40 {
            try Task.checkCancellation()
            try await Task.sleep(nanoseconds: 500_000_000)
            let result = try await getControlInfo(token: token, carId: carId, taskId: taskId)
            let info = result["data"] as? [String: Any] ?? [:]
            let status = jsonString(info, "handleStatus")
            if status == "Completed" { return .completed }
            if status == "Failed" {
                let desc = jsonString(info, "handleStatusDesc", "执行失败")
                throw ApiError(code: -1, message: desc)
            }
        }
        return .sentUnconfirmed
    }

    // MARK: - 1004 账户安全验证

    func sendSecuritySms(token: String, deviceId: String) async throws {
        let body = form([
            ("usage", "updatePhone"),
            ("token", token),
            ("isNev", "1"),
            ("deviceId", deviceId)
        ])
        let response = try await rawRequest(
            "\(incall)/app2/api/code/cac/sms",
            method: "POST",
            formBody: body,
            headers: ["vcs-app-id": "changanFun"]
        )
        _ = try requireOk(try parseObject(response.text))
    }

    func submitSecurityAuth(token: String, carId: String, authCode: String, deviceId: String) async throws {
        let body = form([
            ("authCode", authCode),
            ("carId", carId),
            ("token", token),
            ("isNev", "1"),
            ("deviceId", deviceId)
        ])
        let response = try await rawRequest(
            "\(incall)/api/car/controlAuth",
            method: "POST",
            formBody: body,
            headers: ["vcs-app-id": "changanFun"]
        )
        let primary = try parseObject(response.text)
        if isOk(primary) { return }
        let fallbackResponse = try await rawRequest(
            "\(miov)/app2/api/control/auth",
            method: "POST",
            formBody: body,
            headers: ["vcs-app-id": "changanFun"]
        )
        let fallback = try parseObject(fallbackResponse.text)
        if isOk(fallback) { return }
        _ = try requireOk(primary)
    }
}
