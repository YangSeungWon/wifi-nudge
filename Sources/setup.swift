import SwiftUI
import AppKit
import CoreLocation
import CoreWLAN

struct NetRow: Identifiable {
    let id: String          // SSID
    var rssi: Int?          // 근처에 없으면 nil
    var band: String
    var secured: Bool
    var enterprise = false
    var selected: Bool
    var hasPassword: Bool
    var importing = false
    var importFailed = false
}

final class SetupModel: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var locAuthorized = false
    @Published var rows: [NetRow] = []
    @Published var showAll = false
    @Published var agent: AgentState = agentState()
    var agentOn: Bool { agent == .on }
    @Published var weak: Int
    @Published var margin: Int
    @Published var slowPing: Int
    @Published var loss: Int
    @Published var pen24: Int
    @Published var scanning = false

    private let lm = CLLocationManager()

    override init() {
        let cfg = loadConfig() ?? Config()
        weak = cfg.weakThreshold; margin = cfg.margin; slowPing = cfg.slowPingMs; loss = cfg.lossPercent; pen24 = cfg.band24Penalty
        super.init()
        lm.delegate = self
        updateLoc()
        refresh(selected: Set(cfg.networks))
    }

    private func updateLoc() {
        let s = lm.authorizationStatus
        locAuthorized = (s == .authorizedAlways)
    }
    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        let was = locAuthorized
        updateLoc()
        if locAuthorized && !was { refresh(selected: Set(rows.filter(\.selected).map(\.id))) }
    }
    func requestLocation() {
        if lm.authorizationStatus == .notDetermined { lm.requestAlwaysAuthorization() }
        else { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices")!) }
    }

    func refresh(selected: Set<String>) {
        scanning = true
        DispatchQueue.global().async {
            let near = strongestBySSID(scan())
            let known = preferredNetworks()
            var rows: [NetRow] = []
            for s in Set(known).union(selected) {
                let n = near[s]
                rows.append(NetRow(id: s, rssi: n?.rssiValue, band: bandName(n?.wlanChannel),
                                   secured: n.map(isSecured) ?? true,
                                   enterprise: n.map(isEnterprise) ?? false,
                                   selected: selected.contains(s), hasPassword: kcHas(s)))
            }
            rows.sort { a, b in
                if a.selected != b.selected { return a.selected }
                if (a.rssi != nil) != (b.rssi != nil) { return a.rssi != nil }
                return (a.rssi ?? -200, b.id) > (b.rssi ?? -200, a.id)
            }
            DispatchQueue.main.async { self.rows = rows; self.scanning = false }
        }
    }

    var visibleRows: [NetRow] { showAll ? rows : rows.filter { $0.selected || $0.rssi != nil } }
    var hiddenCount: Int { rows.count - rows.filter { $0.selected || $0.rssi != nil }.count }
    var selectedRows: [NetRow] { rows.filter(\.selected) }
    var missingPw: [NetRow] { selectedRows.filter { !$0.hasPassword && !$0.enterprise } }
    var targetCount: Int { selectedRows.filter { !$0.enterprise }.count }

    func toggle(_ id: String) {
        guard let i = rows.firstIndex(where: { $0.id == id }) else { return }
        rows[i].selected.toggle(); save()
    }

    func importMissing() {
        let targets = missingPw.map(\.id)
        for t in targets { if let i = rows.firstIndex(where: { $0.id == t }) { rows[i].importing = true; rows[i].importFailed = false } }
        DispatchQueue.global().async {
            for t in targets {
                let ok = importPassword(t)
                DispatchQueue.main.async {
                    if let i = self.rows.firstIndex(where: { $0.id == t }) {
                        self.rows[i].importing = false; self.rows[i].hasPassword = ok; self.rows[i].importFailed = !ok
                    }
                }
            }
        }
    }

    func refreshAgent() { agent = agentState() }

    func toggleAgent(_ on: Bool) {
        save()
        if on { requestNotificationPermission() }
        agent = setAgent(on)
    }

    func save() {
        var c = Config()
        c.networks = selectedRows.map(\.id); c.weakThreshold = weak; c.margin = margin
        c.slowPingMs = slowPing; c.lossPercent = loss; c.band24Penalty = pen24
        saveConfig(c)
    }
}

// ---- 화면 ----

struct StepHeader: View {
    let num: Int; let title: String; let done: Bool; let subtitle: String
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle().fill(done ? Color.green : Color.accentColor).frame(width: 26, height: 26)
                if done { Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)).foregroundStyle(.white) }
                else { Text("\(num)").font(.system(size: 14, weight: .bold)).foregroundStyle(.white) }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 16, weight: .bold))
                Text(subtitle).font(.system(size: 12)).foregroundStyle(.secondary)
            }
            Spacer()
        }
    }
}

struct BigButton: View {
    let title: String; var icon: String? = nil; var prominent = true; let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon { Image(systemName: icon) }
                Text(title)
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(prominent ? .white : .primary)
            .padding(.horizontal, 16).padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 9).fill(prominent ? Color.accentColor : Color.secondary.opacity(0.15)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct SetupView: View {
    @ObservedObject var m: SetupModel
    let onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 제목
            HStack(spacing: 12) {
                Image(systemName: "wifi").font(.system(size: 30, weight: .semibold)).foregroundStyle(Color.accentColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text("WifiNudge 설정").font(.system(size: 22, weight: .bold))
                    Text("약한 Wi-Fi에 붙어 있으면 더 센 네트워크로 바꾸라고 알려줘요")
                        .font(.system(size: 13)).foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, 20)

            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    step1; step2; step3; step4
                }
                .padding(.trailing, 6)
            }

            Divider().padding(.vertical, 14)
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(statusLine).font(.system(size: 12)).foregroundStyle(.secondary)
                    HStack(spacing: 10) {
                        Text("v\(appVersion)").font(.system(size: 11)).foregroundStyle(.tertiary)
                        Button("로그 보기") { NSWorkspace.shared.open(URL(fileURLWithPath: logPath)) }
                            .buttonStyle(.link).font(.system(size: 11))
                        Button("WifiNudge 제거…") { confirmUninstall() }
                            .buttonStyle(.link).font(.system(size: 11)).foregroundStyle(.red)
                    }
                }
                Spacer()
                BigButton(title: "완료", action: { m.save(); onDone() })
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 560, height: 720)
    }

    var statusLine: String {
        let n = m.selectedRows.count
        return m.agentOn ? "✅ \(n)개 네트워크를 30초마다 확인 중" : "백그라운드 확인이 꺼져 있어요"
    }

    // ① 위치 권한
    var step1: some View {
        VStack(alignment: .leading, spacing: 10) {
            StepHeader(num: 1, title: "위치 권한", done: m.locAuthorized,
                       subtitle: "macOS는 위치 권한이 있어야 Wi-Fi 이름을 보여줘요. 위치 자체는 쓰지 않아요.")
            if !m.locAuthorized {
                BigButton(title: "허용하기", icon: "location.fill", action: m.requestLocation).padding(.leading, 38)
            }
        }
    }

    // ② 네트워크 선택
    var step2: some View {
        VStack(alignment: .leading, spacing: 10) {
            StepHeader(num: 2, title: "관리할 네트워크", done: m.selectedRows.count >= 2 && m.targetCount >= 1,
                       subtitle: "서로 바꿔 탈 네트워크를 골라 주세요 (2개 이상). 학교/회사 계정 네트워크는 거기서 빠져나오는 용도로만 쓰여요.")
            VStack(spacing: 6) {
                if m.scanning && m.rows.isEmpty { ProgressView().frame(maxWidth: .infinity) }
                ForEach(m.visibleRows) { r in netRow(r) }
                HStack {
                    if m.hiddenCount > 0 {
                        Button(m.showAll ? "근처에 없는 네트워크 숨기기" : "근처에 없는 네트워크 \(m.hiddenCount)개 더 보기") { m.showAll.toggle() }
                            .buttonStyle(.link).font(.system(size: 12))
                    }
                    Spacer()
                    Button { m.refresh(selected: Set(m.selectedRows.map(\.id))) } label: {
                        Label(m.scanning ? "스캔 중…" : "다시 스캔", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.link).font(.system(size: 12)).disabled(m.scanning)
                }
                .padding(.top, 2)
            }
            .padding(.leading, 38)
            .disabled(!m.locAuthorized)
            .opacity(m.locAuthorized ? 1 : 0.4)
        }
    }

    func netRow(_ r: NetRow) -> some View {
        Button { m.toggle(r.id) } label: {
            HStack(spacing: 10) {
                Image(systemName: r.selected ? "checkmark.square.fill" : "square")
                    .font(.system(size: 17))
                    .foregroundStyle(r.selected ? Color.accentColor : .secondary)
                if let rssi = r.rssi {
                    Image(systemName: "wifi", variableValue: signalLevel(rssi))
                        .foregroundStyle(signalColor(rssi)).frame(width: 20)
                } else {
                    Image(systemName: "wifi.slash").foregroundStyle(.tertiary).frame(width: 20)
                }
                Text(r.id).font(.system(size: 14, weight: r.selected ? .semibold : .regular))
                if r.enterprise {
                    Text("계정 로그인 · 빠져나오기만").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
                        .padding(.horizontal, 6).padding(.vertical, 1).background(Capsule().fill(Color.secondary.opacity(0.18)))
                } else if !r.secured {
                    Text("암호 없음").font(.system(size: 10, weight: .bold)).foregroundStyle(.white)
                        .padding(.horizontal, 6).padding(.vertical, 1).background(Capsule().fill(Color.red))
                }
                Spacer()
                if let rssi = r.rssi {
                    Text("\(r.band)  \(rssi) dBm").font(.system(size: 12).monospacedDigit()).foregroundStyle(.secondary)
                } else {
                    Text("근처에 없음").font(.system(size: 12)).foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 8).fill(r.selected ? Color.accentColor.opacity(0.10) : Color.secondary.opacity(0.05)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // ③ 비밀번호
    var step3: some View {
        VStack(alignment: .leading, spacing: 10) {
            StepHeader(num: 3, title: "비밀번호 가져오기",
                       done: !m.selectedRows.isEmpty && m.missingPw.isEmpty,
                       subtitle: "Mac에 저장된 Wi-Fi 비밀번호를 가져와요. 네트워크마다 Mac 로그인 비밀번호를 한 번씩 물어봐요.")
            VStack(alignment: .leading, spacing: 6) {
                ForEach(m.selectedRows) { r in
                    HStack(spacing: 8) {
                        if r.enterprise { Image(systemName: "minus.circle").foregroundStyle(.secondary) }
                        else if r.importing { ProgressView().controlSize(.small).frame(width: 16) }
                        else if r.hasPassword { Image(systemName: "checkmark.circle.fill").foregroundStyle(.green) }
                        else if r.importFailed { Image(systemName: "xmark.circle.fill").foregroundStyle(.red) }
                        else { Image(systemName: "circle.dashed").foregroundStyle(.secondary) }
                        Text(r.id).font(.system(size: 13))
                        if r.enterprise {
                            Text("계정 로그인 방식 · 비밀번호 필요 없음").font(.system(size: 11)).foregroundStyle(.secondary)
                        } else if r.importFailed {
                            Text("취소됐거나 이 Mac에 저장된 비밀번호가 없어요").font(.system(size: 11)).foregroundStyle(.red)
                        }
                    }
                }
                if !m.missingPw.isEmpty {
                    BigButton(title: "\(m.missingPw.count)개 가져오기", icon: "key.fill", action: m.importMissing)
                        .padding(.top, 4)
                }
            }
            .padding(.leading, 38)
            .disabled(m.selectedRows.isEmpty)
            .opacity(m.selectedRows.isEmpty ? 0.4 : 1)
        }
    }

    // ④ 백그라운드
    var step4: some View {
        VStack(alignment: .leading, spacing: 12) {
            StepHeader(num: 4, title: "백그라운드 확인", done: m.agentOn,
                       subtitle: "30초마다 신호와 응답 시간을 확인하고, 기준에 걸리면 선택 창을 띄워요. 집중 모드여도 떠요.")
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Text("지금 연결이").font(.system(size: 13))
                    Stepper("\(m.weak) dBm", value: $m.weak, in: -85 ... -45, step: 5).font(.system(size: 13, weight: .semibold).monospacedDigit())
                    Text("보다 약하고").font(.system(size: 13))
                }
                HStack(spacing: 8) {
                    Text("다른 네트워크가").font(.system(size: 13))
                    Stepper("\(m.margin) dB", value: $m.margin, in: 5 ... 40, step: 5).font(.system(size: 13, weight: .semibold).monospacedDigit())
                    Text("이상 세면 알려줘요").font(.system(size: 13))
                }
                HStack(spacing: 8) {
                    Text("2.4GHz는").font(.system(size: 13))
                    Stepper("\(m.pen24) dB", value: $m.pen24, in: 0 ... 15, step: 1).font(.system(size: 13, weight: .semibold).monospacedDigit())
                    Text("낮게 쳐서 판단 (간섭이 많아서)").font(.system(size: 13))
                }
                Text("또는").font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
                HStack(spacing: 8) {
                    Text("공유기 응답이").font(.system(size: 13))
                    Stepper("\(m.slowPing) ms", value: $m.slowPing, in: 50 ... 500, step: 25).font(.system(size: 13, weight: .semibold).monospacedDigit())
                    Text("이상이거나").font(.system(size: 13))
                }
                HStack(spacing: 8) {
                    Text("손실이").font(.system(size: 13))
                    Stepper("\(m.loss)%", value: $m.loss, in: 5 ... 90, step: 5).font(.system(size: 13, weight: .semibold).monospacedDigit())
                    Text("이상인 게 두 번 연속이면 알려줘요").font(.system(size: 13))
                }
                HStack(spacing: 10) {
                    if m.agentOn {
                        Label("켜짐", systemImage: "checkmark.circle.fill").foregroundStyle(.green).font(.system(size: 14, weight: .semibold))
                        BigButton(title: "끄기", prominent: false, action: { m.toggleAgent(false) })
                    } else if m.agent == .needsApproval {
                        Label("시스템 설정 → 로그인 항목에서 WifiNudge를 허용해 주세요", systemImage: "exclamationmark.circle.fill")
                            .foregroundStyle(.orange).font(.system(size: 13, weight: .semibold))
                        BigButton(title: "다시 확인", prominent: false, action: m.refreshAgent)
                    } else {
                        BigButton(title: "켜기", icon: "play.fill", action: { m.toggleAgent(true) })
                    }
                }
            }
            .padding(.leading, 38)
            .disabled(m.selectedRows.count < 2 || m.targetCount < 1)
            .opacity(m.selectedRows.count < 2 || m.targetCount < 1 ? 0.4 : 1)
            .onChange(of: m.weak) { _ in m.save() }
            .onChange(of: m.margin) { _ in m.save() }
            .onChange(of: m.slowPing) { _ in m.save() }
            .onChange(of: m.loss) { _ in m.save() }
            .onChange(of: m.pen24) { _ in m.save() }
        }
    }
}

let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"

func confirmUninstall() {
    let a = NSAlert()
    a.messageText = "WifiNudge를 제거할까요?"
    a.informativeText = "백그라운드 확인을 끄고, 저장한 Wi-Fi 비밀번호 사본과 설정을 지운 뒤 앱을 휴지통으로 옮겨요. macOS에 원래 저장된 Wi-Fi 정보는 그대로예요."
    a.alertStyle = .warning
    a.addButton(withTitle: "제거")
    a.addButton(withTitle: "취소")
    a.buttons[0].hasDestructiveAction = true
    if a.runModal() == .alertFirstButtonReturn { uninstallEverything() }
}

final class CloseWatcher: NSObject, NSWindowDelegate {
    func windowWillClose(_ notification: Notification) { exit(0) }
}

func runSetup() {
    let app = NSApplication.shared
    app.setActivationPolicy(.regular)
    let model = SetupModel()
    let win = NSWindow(contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView],
                       backing: .buffered, defer: false)
    win.titlebarAppearsTransparent = true
    win.titleVisibility = .hidden
    win.isMovableByWindowBackground = true
    let watcher = CloseWatcher()
    win.delegate = watcher
    win.contentView = NSHostingView(rootView: SetupView(m: model, onDone: { win.close() }))
    win.setContentSize(win.contentView!.fittingSize)
    win.center()
    app.activate(ignoringOtherApps: true)
    win.makeKeyAndOrderFront(nil)
    let obs = NotificationCenter.default.addObserver(forName: NSApplication.didBecomeActiveNotification,
                                                     object: nil, queue: .main) { _ in model.refreshAgent() }
    withExtendedLifetime((watcher, obs)) { app.run() }
}
