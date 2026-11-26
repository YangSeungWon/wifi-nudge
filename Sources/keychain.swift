import Foundation
import Security

// Wi-Fi 비밀번호는 로그인 키체인에 저장하고, 이 앱(WifiNudge)이 직접 만든 항목이라
// 기본 ACL이 "WifiNudge만 확인 없이 접근"이 된다. 다른 프로그램(/usr/bin/security 포함)은 확인 창이 뜬다.

let kcService = Bundle.main.bundleIdentifier ?? "io.github.yangseungwon.wifinudge"

private func baseQuery(_ ssid: String) -> [String: Any] {
    [kSecClass as String: kSecClassGenericPassword,
     kSecAttrService as String: kcService,
     kSecAttrAccount as String: ssid]
}

/// 비밀번호가 저장돼 있는지만 확인 (데이터를 읽지 않으므로 확인 창이 뜨지 않음)
func kcHas(_ ssid: String) -> Bool {
    var q = baseQuery(ssid)
    q[kSecReturnAttributes as String] = true
    return SecItemCopyMatching(q as CFDictionary, nil) == errSecSuccess
}

func kcRead(_ ssid: String) -> String? {
    var q = baseQuery(ssid)
    q[kSecReturnData as String] = true
    var out: AnyObject?
    guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess,
          let d = out as? Data, let s = String(data: d, encoding: .utf8), !s.isEmpty else { return nil }
    return s
}

@discardableResult
func kcWrite(_ ssid: String, _ pw: String) -> OSStatus {
    SecItemDelete(baseQuery(ssid) as CFDictionary)
    var q = baseQuery(ssid)
    q[kSecValueData as String] = Data(pw.utf8)
    q[kSecAttrLabel as String] = "wifi-nudge: \(ssid)"
    return SecItemAdd(q as CFDictionary, nil)
}

func kcDelete(_ ssid: String) {
    SecItemDelete(baseQuery(ssid) as CFDictionary)
}

/// 이 앱이 저장한 모든 비밀번호 삭제
func kcDeleteAll() {
    let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                            kSecAttrService as String: kcService]
    while SecItemDelete(q as CFDictionary) == errSecSuccess {}
}
