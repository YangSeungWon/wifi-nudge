// 앱 아이콘(1024px PNG) 생성: swift scripts/make-icon.swift <out.png>
import AppKit

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon_1024.png"
let size: CGFloat = 1024
let img = NSImage(size: NSSize(width: size, height: size))
img.lockFocus()

// macOS 아이콘 그리드: 824px 둥근 사각형, 가운데 정렬
let inset: CGFloat = 100
let rect = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
let path = NSBezierPath(roundedRect: rect, xRadius: 185, yRadius: 185)
NSGradient(colors: [NSColor(red: 0.20, green: 0.55, blue: 1.00, alpha: 1),
                    NSColor(red: 0.10, green: 0.30, blue: 0.85, alpha: 1)])!
    .draw(in: path, angle: -90)

// Wi-Fi 심볼
let cfg = NSImage.SymbolConfiguration(pointSize: 430, weight: .semibold)
    .applying(.init(paletteColors: [.white]))
if let sym = NSImage(systemSymbolName: "wifi", accessibilityDescription: nil)?.withSymbolConfiguration(cfg) {
    let s = sym.size
    sym.draw(in: NSRect(x: (size - s.width) / 2, y: (size - s.height) / 2 + 30, width: s.width, height: s.height))
}

// 오른쪽 아래 화살표 배지 (전환)
let badge = NSRect(x: 600, y: 170, width: 250, height: 250)
NSColor(red: 0.20, green: 0.80, blue: 0.40, alpha: 1).setFill()
NSBezierPath(ovalIn: badge).fill()
let acfg = NSImage.SymbolConfiguration(pointSize: 140, weight: .heavy).applying(.init(paletteColors: [.white]))
if let arr = NSImage(systemSymbolName: "arrow.left.arrow.right", accessibilityDescription: nil)?.withSymbolConfiguration(acfg) {
    let s = arr.size
    arr.draw(in: NSRect(x: badge.midX - s.width / 2, y: badge.midY - s.height / 2, width: s.width, height: s.height))
}

img.unlockFocus()
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("wrote \(out)")
