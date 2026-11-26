import CoreWLAN
import Foundation
import AppKit
import ServiceManagement
import UserNotifications

// ---- 식별자 & 경로 ----
let bundleID = Bundle.main.bundleIdentifier ?? "io.github.yangseungwon.wifinudge"
let agentPlistName = "\(bundleID).agent.plist"
let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].path
let dataDir = appSupport + "/WifiNudge"
let configPath = dataDir + "/config.json"
let stateFile = dataDir + "/last_prompted"
let logPath = dataDir + "/log.txt"
let slowStreakFile = dataDir + "/slow_streak"
let cooldown: TimeInterval = 600
let dialogTimeout = 90

// ---- 설정 ----
struct Config: Codable {
    var networks: [String] = []     // 관리할 SSID
    var weakThreshold: Int = -55    // 현재 연결이 이보다 약하면
    var margin: Int = 15            // 추천 후보가 이만큼(dB) 더 세면 창 띄움
    var slowPingMs: Int = 100       // 평균 응답이 이보다 길거나
    var lossPercent: Int = 15       // 손실이 이 이상이면 (두 번 연속) 창 띄움
    var band24Penalty: Int = 5      // 2.4GHz는 간섭이 많아 이만큼(dB) 낮게 쳐서 판단

    init() {}
    init(from d: Decoder) throws {   // 예전 설정 파일에 없는 항목은 기본값
        let c = try d.container(keyedBy: CodingKeys.self)
        let def = Config()
        networks = try c.decodeIfPresent([String].self, forKey: .networks) ?? def.networks
        weakThreshold = try c.decodeIfPresent(Int.self, forKey: .weakThreshold) ?? def.weakThreshold
        margin = try c.decodeIfPresent(Int.self, forKey: .margin) ?? def.margin
        slowPingMs = try c.decodeIfPresent(Int.self, forKey: .slowPingMs) ?? def.slowPingMs
        lossPercent = try c.decodeIfPresent(Int.self, forKey: .lossPercent) ?? def.lossPercent
        band24Penalty = try c.decodeIfPresent(Int.self, forKey: .band24Penalty) ?? def.band24Penalty
    }
}

func loadConfig() -> Config? {
    guard let d = FileManager.default.contents(atPath: configPath) else { return nil }
    return try? JSONDecoder().decode(Config.self, from: d)
}
func saveConfig(_ c: Config) {
    try? FileManager.default.createDirectory(atPath: dataDir, withIntermediateDirectories: true)
    let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted, .sortedKeys]
    try? e.encode(c).write(to: URL(fileURLWithPath: configPath))
}

// ---- 로그 (1MB 넘으면 새로 시작) ----
func log(_ s: String) {
    let line = "\(ISO8601DateFormatter().string(from: Date())) \(s)\n"
    print(line, terminator: ""); fflush(stdout)
    try? FileManager.default.createDirectory(atPath: dataDir, withIntermediateDirectories: true)
    if let attrs = try? FileManager.default.attributesOfItem(atPath: logPath),
       (attrs[.size] as? Int ?? 0) > 1_000_000 {
        try? FileManager.default.removeItem(atPath: logPath)
    }
    if let h = FileHandle(forWritingAtPath: logPath) {
        h.seekToEndOfFile(); h.write(Data(line.utf8)); try? h.close()
    } else {
        try? line.write(toFile: logPath, atomically: true, encoding: .utf8)
    }
}

@discardableResult
func run(_ path: String, _ args: [String]) -> (Int32, String) {
    let p = Process(); p.executableURL = URL(fileURLWithPath: path); p.arguments = args
    let pipe = Pipe(); p.standardOutput = pipe; p.standardError = pipe
    do { try p.run() } catch { return (-1, "\(error)") }
    p.waitUntilExit()
    let out = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    return (p.terminationStatus, out.trimmingCharacters(in: .whitespacesAndNewlines))
}

// ---- 알림 (전환 완료 같은 가벼운 안내용. 집중 모드에서는 가려질 수 있음) ----
func requestNotificationPermission() {
    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
}

func notify(_ title: String, _ msg: String) {
    let c = UNMutableNotificationContent(); c.title = title; c.body = msg
    let req = UNNotificationRequest(identifier: "wifinudge-\(UUID())", content: c, trigger: nil)
    let done = DispatchSemaphore(value: 0)
    UNUserNotificationCenter.current().add(req) { _ in done.signal() }
    _ = done.wait(timeout: .now() + 3)   // 프로세스가 곧 끝나므로 전달될 때까지 잠깐 기다림
}

func showAlert(_ title: String, _ msg: String) {
    NSApplication.shared.setActivationPolicy(.accessory)
    NSApp.activate(ignoringOtherApps: true)
    let a = NSAlert(); a.messageText = title; a.informativeText = msg
    a.window.level = .floating
    a.runModal()
}

// ---- Wi-Fi ----
let iface: CWInterface? = CWWiFiClient.shared().interface()

func scan() -> [CWNetwork] {
    guard let iface else { return [] }
    return (try? iface.scanForNetworks(withSSID: nil)).map { Array($0) } ?? []
}

/// 판단용 신호 점수: 2.4GHz는 penalty 만큼 낮게
func score(_ rssi: Int, _ ch: CWChannel?, penalty: Int) -> Int {
    ch?.channelBand == .band2GHz ? rssi - penalty : rssi
}

/// SSID별로 가장 좋은 것 하나씩 (2.4GHz 보정 적용)
func strongestBySSID(_ nets: [CWNetwork], penalty: Int = 0) -> [String: CWNetwork] {
    var m: [String: CWNetwork] = [:]
    for n in nets {
        guard let s = n.ssid else { continue }
        if let old = m[s], score(old.rssiValue, old.wlanChannel, penalty: penalty) >= score(n.rssiValue, n.wlanChannel, penalty: penalty) { continue }
        m[s] = n
    }
    return m
}

func bandName(_ c: CWChannel?) -> String {
    switch c?.channelBand {
    case .band2GHz: return "2.4GHz"
    case .band5GHz: return "5GHz"
    case .band6GHz: return "6GHz"
    default: return "?"
    }
}

/// WPA/WPA2/WPA3 개인용 보안을 쓰는 네트워크만 신뢰 (같은 이름의 공개 Wi-Fi 사칭 방지)
func isSecured(_ n: CWNetwork) -> Bool {
    let ok: [CWSecurity] = [.wpaPersonal, .wpaPersonalMixed, .wpa2Personal, .personal, .wpa3Personal, .wpa3Transition]
    return ok.contains { n.supportsSecurity($0) }
}

/// 학교/회사 계정 로그인 방식 (802.1X). 여기서 빠져나오는 용도로만 사용
func isEnterprise(_ n: CWNetwork) -> Bool {
    let e: [CWSecurity] = [.wpaEnterprise, .wpaEnterpriseMixed, .wpa2Enterprise, .enterprise, .wpa3Enterprise]
    return e.contains { n.supportsSecurity($0) }
}

/// macOS에 저장된(이전에 연결했던) Wi-Fi 목록
func preferredNetworks() -> [String] {
    let dev = iface?.interfaceName ?? "en0"
    let (_, out) = run("/usr/sbin/networksetup", ["-listpreferredwirelessnetworks", dev])
    return out.split(separator: "\n").dropFirst().map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
}

/// 시스템 키체인에서 비밀번호를 가져와 앱 전용 항목으로 저장. 관리자 인증 창이 뜸.
/// 비밀번호는 파이프로만 전달되고 명령 인자에 남지 않음.
func importPassword(_ ssid: String) -> Bool {
    let (st, pw) = run("/usr/bin/security", ["find-generic-password", "-D", "AirPort network password",
                                              "-a", ssid, "-w", "/Library/Keychains/System.keychain"])
    return st == 0 && !pw.isEmpty && kcWrite(ssid, pw) == errSecSuccess
}

enum SwitchResult {
    case ok(rssi: Int)
    case failed(title: String, message: String)
}

/// 실제 전환 (UI 없음). 몇 초 걸릴 수 있으니 메인 스레드 밖에서 불러도 됨.
func performSwitch(_ target: String) -> SwitchResult {
    guard let iface else { return .failed(title: L("Couldn't switch Wi-Fi"), message: "Wi-Fi interface not found") }
    guard let pw = kcRead(target) else {
        return .failed(title: L("Couldn't switch Wi-Fi"), message: L("No saved password for %@. Open WifiNudge and import it.", target))
    }
    let found = scan().filter { $0.ssid == target }
    let pen = loadConfig()?.band24Penalty ?? Config().band24Penalty
    guard let net = found.filter(isSecured).max(by: {
        score($0.rssiValue, $0.wlanChannel, penalty: pen) < score($1.rssiValue, $1.wlanChannel, penalty: pen) }) else {
        if found.isEmpty { return .failed(title: L("Couldn't switch Wi-Fi"), message: L("%@ is not in range.", target)) }
        log("REFUSED: \(target) visible but not WPA-secured (possible spoof)")
        return .failed(title: L("⚠️ Switch stopped"), message: L("%@ appears as an unencrypted network. It may be a fake network using the same name, so WifiNudge did not connect.", target))
    }
    do {
        try iface.associate(to: net, password: pw)
    } catch {
        log("associate failed: \(error)")
        return .failed(title: L("Couldn't switch Wi-Fi"), message: "\(target): \(error.localizedDescription)")
    }
    // 연결 완료(주소 받기)까지 최대 8초 기다림
    for _ in 0..<16 {
        if iface.ssid().map({ $0 == target }) ?? true, defaultGateway() != nil { break }
        Thread.sleep(forTimeInterval: 0.5)
    }
    log("switched to \(target)")
    return .ok(rssi: iface.rssiValue())
}

/// 명령줄 `switch <SSID>`용: 결과를 알림/경고창으로
func doSwitch(_ target: String) {
    switch performSwitch(target) {
    case .ok(let rssi): notify(L("Switched Wi-Fi"), "\(target) (\(rssi) dBm)")
    case .failed(let t, let m): showAlert(t, m)
    }
}

// ---- 백그라운드 확인 (로그인 항목, SMAppService) ----
enum AgentState { case on, needsApproval, off }

var agentService: SMAppService { SMAppService.agent(plistName: agentPlistName) }

func agentState() -> AgentState {
    switch agentService.status {
    case .enabled: return .on
    case .requiresApproval: return .needsApproval
    default: return .off
    }
}

@discardableResult
func setAgent(_ on: Bool) -> AgentState {
    do {
        if on { try agentService.register() } else { try agentService.unregister() }
    } catch {
        log("agent \(on ? "register" : "unregister") failed: \(error)")
    }
    let s = agentState()
    if on && s == .needsApproval { SMAppService.openSystemSettingsLoginItems() }
    return s
}

// ---- 완전 삭제 ----
func uninstallEverything() {
    try? agentService.unregister()
    let cfg = loadConfig() ?? Config()
    for s in cfg.networks { kcDelete(s) }
    kcDeleteAll()
    try? FileManager.default.removeItem(atPath: dataDir)
    NSWorkspace.shared.recycle([Bundle.main.bundleURL]) { _, _ in exit(0) }
}

// ---- 응답 시간 측정 ----
struct PingResult { let target: String; let avgMs: Double?; let lossPct: Int }

func defaultGateway() -> String? {
    let (_, out) = run("/sbin/route", ["-n", "get", "default"])
    for line in out.split(separator: "\n") {
        let t = line.trimmingCharacters(in: .whitespaces)
        if t.hasPrefix("gateway:") { return t.dropFirst(8).trimmingCharacters(in: .whitespaces) }
    }
    return nil
}

func ping(_ host: String, count: Int = 8) -> PingResult {
    let (_, out) = run("/sbin/ping", ["-n", "-q", "-c", "\(count)", "-i", "0.25", "-t", "4", host])
    var loss = 100; var avg: Double? = nil
    for line in out.split(separator: "\n") {
        if line.contains("packet loss"),
           let m = line.range(of: #"([0-9.]+)% packet loss"#, options: .regularExpression) {
            loss = Int(Double(line[m].split(separator: "%")[0]) ?? 100)
        }
        if line.contains("round-trip"), let eq = line.split(separator: "=").last {
            let parts = eq.trimmingCharacters(in: .whitespaces).split(separator: "/")
            if parts.count >= 2 { avg = Double(parts[1]) }
        }
    }
    return PingResult(target: host, avgMs: avg, lossPct: loss)
}

/// 공유기(게이트웨이)까지 측정. ICMP에 응답하지 않는 공유기면 1.1.1.1로 대신 측정
func measureLink() -> PingResult? {
    if let gw = defaultGateway() {
        let r = ping(gw)
        if r.lossPct < 100 { return r }
    }
    let r = ping("1.1.1.1")
    return r.lossPct < 100 ? r : nil   // 둘 다 무응답이면 측정 불가 (판단 보류)
}

// ---- 주기 확인 ----
func runCheck(force: Bool) {
    guard let cfg = loadConfig(), !cfg.networks.isEmpty else { log("not configured"); return }
    guard let iface, let curCh = iface.wlanChannel() else { log("not connected"); return }
    let curRSSI = iface.rssiValue()
    guard curRSSI != 0 else { log("not connected"); return }

    let pen = cfg.band24Penalty
    let curScore = score(curRSSI, curCh, penalty: pen)

    // 응답 시간 먼저 (스캔보다 훨씬 가벼움). 두 번 연속 느리면 '느림'
    let link = measureLink()
    let slowNow = link.map { ($0.avgMs ?? 0) >= Double(cfg.slowPingMs) || $0.lossPct >= cfg.lossPercent } ?? false
    let streak = slowNow ? ((try? String(contentsOfFile: slowStreakFile, encoding: .utf8)).flatMap(Int.init) ?? 0) + 1 : 0
    try? String(streak).write(toFile: slowStreakFile, atomically: true, encoding: .utf8)
    let pingLog = link.map { "ping \($0.target) avg=\($0.avgMs.map { String(format: "%.0f", $0) } ?? "-")ms loss=\($0.lossPct)% streak=\(streak)" } ?? "ping n/a"

    // 신호도 좋고 핑도 정상이면 스캔 생략 (배터리·순간 끊김 절약)
    if !force {
        if curScore >= cfg.weakThreshold && streak < 2 {
            log("ok \(iface.ssid() ?? "?") \(curRSSI)(\(bandName(curCh))) \(pingLog) - scan skipped"); return
        }
        let last = (try? String(contentsOfFile: stateFile, encoding: .utf8)).flatMap(Double.init) ?? 0
        if Date().timeIntervalSince1970 - last < cooldown { log("cooldown \(iface.ssid() ?? "?") \(curRSSI)(\(bandName(curCh))) \(pingLog) - scan skipped"); return }
    }

    let all = scan()
    let managed = strongestBySSID(all.filter { cfg.networks.contains($0.ssid ?? "") && isSecured($0) }, penalty: pen)
    for n in all where cfg.networks.contains(n.ssid ?? "") && !isSecured(n) && !isEnterprise(n) {
        log("WARN: \(n.ssid!) ch\(n.wlanChannel?.channelNumber ?? 0) is not WPA-secured, ignored (possible spoof)")
    }

    // 현재 SSID: 위치 권한이 있으면 바로, 없으면 채널+신호로 추정
    let curName: String? = iface.ssid() ?? all
        .filter { cfg.networks.contains($0.ssid ?? "") && $0.wlanChannel?.channelNumber == curCh.channelNumber }
        .min(by: { abs($0.rssiValue - curRSSI) < abs($1.rssiValue - curRSSI) })?.ssid
    guard let curName, cfg.networks.contains(curName) else {
        log("current not managed: \(iface.ssid() ?? "<ssid hidden: no location permission>") ch\(curCh.channelNumber) \(curRSSI)"); return
    }

    let candidates: [Candidate] = managed.values
        .filter { $0.ssid != curName }
        .map { Candidate(id: $0.ssid!, rssi: $0.rssiValue, band: bandName($0.wlanChannel), hasPassword: kcHas($0.ssid!)) }
        .sorted { $0.score(pen) > $1.score(pen) }
    let recommended = candidates.first(where: { $0.hasPassword })
    log("cur=\(curName) \(curRSSI)(\(bandName(curCh))) rec=\(recommended?.id ?? "-") \(recommended?.rssi ?? 0) others=\(candidates.map { "\($0.id)\($0.rssi)(\($0.band))" }) \(pingLog)")

    guard let rec = recommended ?? (force ? candidates.first : nil) else { return }

    var reason = L("Weak Wi-Fi signal")
    let recScore = rec.score(pen)
    let weakSignal = curScore < cfg.weakThreshold && recScore >= curScore + cfg.margin
    let slowLink = streak >= 2 && recScore >= curScore - 5
    if slowLink, let l = link {
        reason = l.lossPct >= cfg.lossPercent ? L("Connection is dropping (%d%% loss)", l.lossPct)
                                              : L("Slow response (avg %d ms)", Int(l.avgMs ?? 0))
    }

    if !force {
        guard weakSignal || slowLink else { return }
        try? String(Date().timeIntervalSince1970).write(toFile: stateFile, atomically: true, encoding: .utf8)
    }

    // 전환은 선택 창 안에서 진행 (진행 중 → 완료 표시 후 닫힘)
    let choice = showPicker(reason: reason, current: (curName, curRSSI, bandName(curCh)),
                            candidates: candidates, recommended: rec.id, timeout: dialogTimeout)
    log("choice=\(choice ?? "ignore")")
    if choice != nil {
        // 전환했으면 대기 시간 없이 다음 검사부터 다시 판단 (대기는 "무시"했을 때만)
        try? FileManager.default.removeItem(atPath: slowStreakFile)
        try? FileManager.default.removeItem(atPath: stateFile)
    }
}
