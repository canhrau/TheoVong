import Foundation
import LocalAuthentication
import Security

@MainActor
final class SecurityManager: ObservableObject {
    @Published var isLockEnabled: Bool {
        didSet { UserDefaults.standard.set(isLockEnabled, forKey: "tv_lock_enabled") }
    }
    @Published var useBiometrics: Bool {
        didSet { UserDefaults.standard.set(useBiometrics, forKey: "tv_use_biometrics") }
    }
    @Published var isUnlocked: Bool = true
    @Published var authError: String? = nil

    private let pinKey = "com.theovong.app.pin"
    private let apiKeyAccount = "com.theovong.app.gemini_api_key"

    init() {
        let enabled = UserDefaults.standard.bool(forKey: "tv_lock_enabled")
        let bio = UserDefaults.standard.object(forKey: "tv_use_biometrics") as? Bool ?? true
        self.isLockEnabled = enabled
        self.useBiometrics = bio
        self.isUnlocked = !enabled
    }

    var hasPIN: Bool {
        guard let pin = getPIN() else { return false }
        return pin.count == 4
    }

    var biometricTypeName: String {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return "Face ID / Touch ID"
        }
        switch context.biometryType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        default: return "Sinh trắc học"
        }
    }

    var canUseBiometrics: Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

    func lockIfNeeded() {
        if isLockEnabled {
            isUnlocked = false
            authError = nil
        }
    }

    func authenticateWithBiometrics() {
        let context = LAContext()
        var error: NSError?
        let reason = "Mở khóa Theo Vong để xem dữ liệu cá nhân của bạn"

        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { [weak self] success, evalError in
                Task { @MainActor in
                    if success {
                        self?.isUnlocked = true
                        self?.authError = nil
                    } else if let evalError = evalError {
                        self?.authError = evalError.localizedDescription
                    }
                }
            }
        } else {
            authError = "Thiết bị chưa bật Face ID / Touch ID. Hãy nhập mã PIN."
        }
    }

    func verifyPIN(_ input: String) -> Bool {
        guard let saved = getPIN() else {
            isUnlocked = true
            return true
        }
        if input == saved {
            isUnlocked = true
            authError = nil
            return true
        } else {
            authError = "Mã PIN không đúng, vui lòng thử lại."
            return false
        }
    }

    func savePIN(_ pin: String) {
        saveKeychain(value: pin, account: pinKey)
    }

    func getPIN() -> String? {
        readKeychain(account: pinKey)
    }

    func clearPIN() {
        deleteKeychain(account: pinKey)
    }

    // MARK: - Gemini API Key (Stored securely in Keychain)
    func saveGeminiAPIKey(_ key: String) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            deleteKeychain(account: apiKeyAccount)
        } else {
            saveKeychain(value: trimmed, account: apiKeyAccount)
        }
    }

    func getGeminiAPIKey() -> String {
        readKeychain(account: apiKeyAccount) ?? ""
    }

    // MARK: - Keychain Helpers
    private func saveKeychain(value: String, account: String) {
        guard let data = value.data(using: .utf8) else { return }
        deleteKeychain(account: account)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        if status != errSecSuccess {
            UserDefaults.standard.set(value, forKey: account)
        }
    }

    private func readKeychain(account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecSuccess, let data = result as? Data, let str = String(data: data, encoding: .utf8) {
            return str
        }
        return UserDefaults.standard.string(forKey: account)
    }

    private func deleteKeychain(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
        UserDefaults.standard.removeObject(forKey: account)
    }
}
