import Foundation
import Security
import CryptoKit
import LocalAuthentication

/// 凭据只存 iOS Keychain（本机、设备解锁后可用），永不上传。
enum KeychainStore {
    private static let service = "com.tifen.mailhub.credentials"

    static func save(_ value: String, account: String) {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
        var add = query
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(add as CFDictionary, nil)
    }

    static func read(account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }

    /// 本机缓存加密密钥，生成后只存 Keychain。
    static func cacheKey() -> SymmetricKey {
        if let existing = read(account: "cache-key-v1"),
           let data = Data(base64Encoded: existing) {
            return SymmetricKey(data: data)
        }
        let key = SymmetricKey(size: .bits256)
        let raw = key.withUnsafeBytes { Data($0) }
        save(raw.base64EncodedString(), account: "cache-key-v1")
        return key
    }
}

/// 本机加密缓存：AES-GCM，密钥在 Keychain。
/// 文件保护必须用 untilFirstUserAuthentication，不能用 complete：
/// complete 在锁屏时完全不可读，后台查信读不到账号与基线，永远不会弹通知。
/// untilFirstUserAuthentication 与 Keychain 的 AfterFirstUnlock 对齐，
/// 首次解锁后锁屏仍可读，重启未解锁前不可读；内容本身仍是 AES-GCM 密文。
enum EncryptedCache {
    private static var fileURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("mailhub-cache.bin")
    }

    static func save<T: Encodable>(_ value: T) {
        guard let plain = try? JSONEncoder().encode(value),
              let sealed = try? AES.GCM.seal(plain, using: KeychainStore.cacheKey()),
              let combined = sealed.combined else { return }
        #if os(macOS)
        try? combined.write(to: fileURL, options: [.atomic])
        #else
        try? combined.write(to: fileURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        #endif
    }

    static func load<T: Decodable>(_ type: T.Type) -> T? {
        guard let combined = try? Data(contentsOf: fileURL),
              let box = try? AES.GCM.SealedBox(combined: combined),
              let plain = try? AES.GCM.open(box, using: KeychainStore.cacheKey()) else { return nil }
        return try? JSONDecoder().decode(type, from: plain)
    }

    static func wipe() {
        try? FileManager.default.removeItem(at: fileURL)
    }
}

enum BiometricLock {
    static func authenticate(reason: String) async -> Bool {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else { return true }
        return await withCheckedContinuation { continuation in
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, _ in
                continuation.resume(returning: success)
            }
        }
    }
}
