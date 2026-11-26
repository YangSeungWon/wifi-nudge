import SwiftUI
import AppKit

struct Candidate: Identifiable {
    let id: String      // SSID
    let rssi: Int
    let band: String
    let hasPassword: Bool
    func score(_ penalty: Int) -> Int { band == "2.4GHz" ? rssi - penalty : rssi }
}

func signalColor(_ rssi: Int) -> Color {
    rssi >= -55 ? .green : rssi >= -67 ? .orange : .red
}
func signalLevel(_ rssi: Int) -> Double {
    rssi >= -55 ? 1.0 : rssi >= -67 ? 0.66 : rssi >= -75 ? 0.33 : 0.05
}

final class PickerModel: ObservableObject {
    @Published var selected: String
    @Published var remaining: Int
    init(selected: String, remaining: Int) { self.selected = selected; self.remaining = remaining }
}

struct PickerView: View {
    let reason: String
    let current: (name: String, rssi: Int, band: String)
    let candidates: [Candidate]
    let recommended: String
    @ObservedObject var model: PickerModel
    let onSwitch: () -> Void
    let onIgnore: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            // 헤더
            HStack(spacing: 14) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(.orange)
                VStack(alignment: .leading, spacing: 4) {
                    Text(reason)
                        .font(.system(size: 21, weight: .bold))
                    HStack(spacing: 6) {
                        Text(L("Now"))
                            .foregroundStyle(.secondary)
                        Text(current.name).fontWeight(.semibold)
                        Text("\(current.rssi) dBm")
                            .fontWeight(.bold)
                            .foregroundStyle(signalColor(current.rssi))
                        Text(current.band).foregroundStyle(.secondary)
                    }
                    .font(.system(size: 14))
                }
            }

            // 후보 목록
            VStack(spacing: 8) {
                ForEach(candidates) { c in row(c) }
            }

            // 버튼
            HStack(spacing: 12) {
                Button(action: onIgnore) {
                    Text(L("Ignore"))
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 110)
                        .padding(.vertical, 13)
                        .background(RoundedRectangle(cornerRadius: 11).fill(Color.secondary.opacity(0.14)))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.cancelAction)

                Button(action: onSwitch) {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.right.circle.fill")
                        Text(L("Switch to %@", model.selected))
                    }
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(RoundedRectangle(cornerRadius: 11).fill(Color.accentColor))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.defaultAction)
            }

            Text(L("Closes in %d s · Return to switch · Esc to ignore", model.remaining))
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
                .frame(maxWidth: .infinity)
        }
        .padding(24)
        .frame(width: 500)
    }

    @ViewBuilder
    func row(_ c: Candidate) -> some View {
        let isSel = model.selected == c.id
        let isRec = c.id == recommended
        Button {
            if c.hasPassword { model.selected = c.id }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isSel ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 16))
                    .foregroundStyle(isSel ? Color.accentColor : .secondary)
                Image(systemName: "wifi", variableValue: signalLevel(c.rssi))
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(signalColor(c.rssi))
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(c.id).font(.system(size: isRec ? 16 : 14, weight: isRec ? .bold : .medium))
                            .lineLimit(1).truncationMode(.middle).layoutPriority(1)
                        if isRec {
                            Text(L("Recommended"))
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 7).padding(.vertical, 2)
                                .background(Capsule().fill(Color.green))
                                .fixedSize()
                        }
                    }
                    Text(c.hasPassword ? c.band : L("%@ · password not saved", c.band))
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(c.rssi) dBm")
                    .font(.system(size: 14, weight: .semibold).monospacedDigit())
                    .foregroundStyle(signalColor(c.rssi))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, isRec ? 12 : 9)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSel ? Color.accentColor.opacity(0.12) : Color.secondary.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(isSel ? Color.accentColor : Color.clear, lineWidth: 2)
            )
            .contentShape(Rectangle())
            .opacity(c.hasPassword ? 1 : 0.45)
        }
        .buttonStyle(.plain)
        .disabled(!c.hasPassword)
    }
}

/// 선택한 SSID를 반환. 무시/시간초과면 nil.
func showPicker(reason: String, current: (String, Int, String), candidates: [Candidate],
                recommended: String, timeout: Int) -> String? {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)

    let model = PickerModel(selected: recommended, remaining: timeout)
    var result: String? = nil

    let panel = NSPanel(contentRect: .zero,
                        styleMask: [.titled, .fullSizeContentView],
                        backing: .buffered, defer: false)
    panel.titlebarAppearsTransparent = true
    panel.titleVisibility = .hidden
    panel.isMovableByWindowBackground = true
    panel.level = .floating
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

    let view = PickerView(reason: reason, current: (current.0, current.1, current.2),
                          candidates: candidates, recommended: recommended, model: model,
                          onSwitch: { result = model.selected; app.stopModal() },
                          onIgnore: { result = nil; app.stopModal() })
    panel.contentView = NSHostingView(rootView: view)
    panel.setContentSize(panel.contentView!.fittingSize)
    panel.center()

    let timer = Timer(timeInterval: 1, repeats: true) { _ in
        model.remaining -= 1
        if model.remaining <= 0 { app.stopModal() }
    }
    RunLoop.main.add(timer, forMode: .modalPanel)

    app.activate(ignoringOtherApps: true)
    panel.makeKeyAndOrderFront(nil)
    app.runModal(for: panel)
    timer.invalidate()
    panel.orderOut(nil)
    return result
}

/// README용 스크린샷: 가상의 네트워크 이름으로 선택 창을 PNG로 렌더링
@MainActor
func renderDemoPicker(to path: String, dark: Bool) {
    let cands = [
        Candidate(id: "Home-Living-5G", rssi: -38, band: "5GHz", hasPassword: true),
        Candidate(id: "Home-Living", rssi: -41, band: "2.4GHz", hasPassword: true),
        Candidate(id: "Office-WiFi", rssi: -71, band: "5GHz", hasPassword: false),
    ]
    let model = PickerModel(selected: cands[0].id, remaining: 87)
    let view = PickerView(reason: L("Weak Wi-Fi signal"), current: ("Home-Room", -78, "5GHz"),
                          candidates: cands, recommended: cands[0].id, model: model,
                          onSwitch: {}, onIgnore: {})
        .background(Color(nsColor: .windowBackgroundColor))
        .environment(\.colorScheme, dark ? .dark : .light)
    let r = ImageRenderer(content: view)
    r.scale = 2
    guard let img = r.nsImage, let tiff = img.tiffRepresentation,
          let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else { return }
    try? png.write(to: URL(fileURLWithPath: path))
}
