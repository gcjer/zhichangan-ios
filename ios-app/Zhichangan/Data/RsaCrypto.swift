import Foundation
import Security

enum RsaCrypto {
    /// 使用服务端 X.509 SubjectPublicKeyInfo 公钥做 RSA-OAEP(SHA-256) 加密。
    static func encryptOAEP(_ plaintext: String, publicKeyBase64: String) throws -> String {
        let cleaned = publicKeyBase64.components(separatedBy: .whitespacesAndNewlines).joined()
        guard let der = Data(base64Encoded: cleaned) else {
            throw ApiError(code: -1, message: "控车公钥格式错误")
        }
        let pkcs1 = try extractPKCS1(from: der)
        let attributes: [String: Any] = [
            kSecAttrKeyType as String: kSecAttrKeyTypeRSA,
            kSecAttrKeyClass as String: kSecAttrKeyClassPublic
        ]
        var error: Unmanaged<CFError>?
        guard let key = SecKeyCreateWithData(pkcs1 as CFData, attributes as CFDictionary, &error) else {
            let reason = error?.takeRetainedValue().localizedDescription ?? "未知错误"
            throw ApiError(code: -1, message: "解析控车公钥失败：\(reason)")
        }
        guard let data = plaintext.data(using: .utf8) else {
            throw ApiError(code: -1, message: "控车数据编码失败")
        }
        guard let encrypted = SecKeyCreateEncryptedData(key, .rsaEncryptionOAEPSHA256, data as CFData, &error) as Data? else {
            let reason = error?.takeRetainedValue().localizedDescription ?? "未知错误"
            throw ApiError(code: -1, message: "控车数据加密失败：\(reason)")
        }
        return encrypted.base64EncodedString()
    }

    private static func readTLV(_ data: Data, _ index: inout Int) throws -> (tag: UInt8, value: Data) {
        guard index < data.count else {
            throw ApiError(code: -1, message: "公钥 DER 数据不完整")
        }
        let tag = data[index]
        index += 1
        guard index < data.count else {
            throw ApiError(code: -1, message: "公钥 DER 长度缺失")
        }
        var length = Int(data[index])
        index += 1
        if length & 0x80 != 0 {
            let count = length & 0x7f
            guard count > 0, count <= 4, index + count <= data.count else {
                throw ApiError(code: -1, message: "公钥 DER 长度非法")
            }
            length = 0
            for _ in 0..<count {
                length = (length << 8) | Int(data[index])
                index += 1
            }
        }
        guard length >= 0, index + length <= data.count else {
            throw ApiError(code: -1, message: "公钥 DER 内容越界")
        }
        let value = data.subdata(in: index..<(index + length))
        index += length
        return (tag, value)
    }

    /// X.509 SubjectPublicKeyInfo -> PKCS#1 RSAPublicKey。
    private static func extractPKCS1(from der: Data) throws -> Data {
        var outerIndex = 0
        let outer = try readTLV(der, &outerIndex)
        guard outer.tag == 0x30 else {
            throw ApiError(code: -1, message: "公钥不是有效的 X.509 结构")
        }
        var index = 0
        let algorithm = try readTLV(outer.value, &index)
        guard algorithm.tag == 0x30 else {
            throw ApiError(code: -1, message: "公钥算法标识缺失")
        }
        let bitString = try readTLV(outer.value, &index)
        guard bitString.tag == 0x03, bitString.value.count > 1 else {
            throw ApiError(code: -1, message: "公钥 BIT STRING 缺失")
        }
        guard bitString.value.first == UInt8(0) else {
            throw ApiError(code: -1, message: "公钥 BIT STRING 未对齐")
        }
        return Data(bitString.value.dropFirst())
    }
}
