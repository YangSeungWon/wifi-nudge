import Foundation
import AppKit

// 실행 모드
//   (인자 없음)          설정 창 (앱을 더블클릭했을 때)
//   check [--force]      주기 확인 (로그인 항목이 호출 → check-app 으로 재실행)
//   check-app [--force]  실제 확인 (앱 권한으로 실행됨)
//   switch <SSID>        해당 네트워크로 전환
//   import <SSID>...     시스템 키체인에서 비밀번호 가져오기

let args = Array(CommandLine.arguments.dropFirst()).filter { !$0.hasPrefix("-psn_") }

switch args.first {
case "check":
    // 로그인 항목(launchd)이 직접 실행하면 macOS가 위치 권한을 이 앱 것으로 인정하지 않아
    // Wi-Fi 이름이 가려진다. LaunchServices(open)로 다시 실행해서 앱 권한으로 확인한다.
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/usr/bin/open")
    p.arguments = ["-n", "-g", "-W", Bundle.main.bundlePath, "--args", "check-app"] + (args.contains("--force") ? ["--force"] : [])
    try? p.run(); p.waitUntilExit()
case "check-app":
    runCheck(force: args.contains("--force"))
case "switch" where args.count >= 2:
    doSwitch(args[1])
case "import" where args.count >= 2:
    var lines: [String] = []
    for s in args.dropFirst() { lines.append(importPassword(s) ? "✅ \(s)" : "❌ \(s)") }
    log("import: \(lines)")
    showAlert(L("Import Wi-Fi passwords"), lines.joined(separator: "\n"))
case "render-demo" where args.count >= 2:
    NSApplication.shared.setActivationPolicy(.prohibited)
    MainActor.assumeIsolated {
        renderDemoPicker(to: args[1] + "/picker.png", dark: false)
        renderDemoPicker(to: args[1] + "/picker-dark.png", dark: true)
        if args.contains("--phases") {   // 개발용: 전환 진행 상태 화면 확인
            renderDemoPicker(to: args[1] + "/phase-switching.png", dark: false, phase: .switching)
            renderDemoPicker(to: args[1] + "/phase-done.png", dark: true, phase: .done)
            renderDemoPicker(to: args[1] + "/phase-failed.png", dark: false,
                             phase: .failed(title: L("Couldn't switch Wi-Fi"), message: L("%@ is not in range.", "Home-Living-5G")))
        }
    }
default:
    runSetup()
}
exit(0)
