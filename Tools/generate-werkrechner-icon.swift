import AppKit

let baseURL = URL(fileURLWithPath: CommandLine.arguments[1])
let iconURL = baseURL.appendingPathComponent("WerkRechner/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
let darkIconURL = baseURL.appendingPathComponent("WerkRechner/Assets.xcassets/AppIcon.appiconset/AppIcon-Dark.png")
let tintedIconURL = baseURL.appendingPathComponent("WerkRechner/Assets.xcassets/AppIcon.appiconset/AppIcon-Tinted.png")

func drawIcon(background: NSColor, accent: NSColor, text: NSColor, url: URL) throws {
    let size = NSSize(width: 1024, height: 1024)
    let image = NSImage(size: size)
    image.lockFocus()

    background.setFill()
    NSBezierPath(rect: NSRect(origin: .zero, size: size)).fill()

    let panel = NSBezierPath(roundedRect: NSRect(x: 126, y: 136, width: 772, height: 752), xRadius: 92, yRadius: 92)
    NSColor.white.withAlphaComponent(0.94).setFill()
    panel.fill()

    let display = NSBezierPath(roundedRect: NSRect(x: 188, y: 626, width: 648, height: 176), xRadius: 42, yRadius: 42)
    NSColor(calibratedRed: 0.87, green: 0.93, blue: 0.89, alpha: 1).setFill()
    display.fill()

    accent.setFill()
    let equals = NSBezierPath(roundedRect: NSRect(x: 598, y: 244, width: 238, height: 132), xRadius: 34, yRadius: 34)
    equals.fill()

    let yellow = NSColor(calibratedRed: 0.96, green: 0.76, blue: 0.22, alpha: 1)
    yellow.setFill()
    for rect in [
        NSRect(x: 598, y: 420, width: 238, height: 132),
        NSRect(x: 598, y: 508, width: 238, height: 44)
    ] {
        NSBezierPath(roundedRect: rect, xRadius: 28, yRadius: 28).fill()
    }

    let keyColor = NSColor(calibratedRed: 0.93, green: 0.96, blue: 0.94, alpha: 1)
    keyColor.setFill()
    for x in [188, 394] {
        for y in [244, 420] {
            NSBezierPath(roundedRect: NSRect(x: x, y: y, width: 160, height: 132), xRadius: 34, yRadius: 34).fill()
        }
    }

    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center

    let brandAttrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 156, weight: .black),
        .foregroundColor: text,
        .paragraphStyle: paragraph
    ]
    NSString(string: "W").draw(in: NSRect(x: 188, y: 642, width: 180, height: 150), withAttributes: brandAttrs)

    let displayAttrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 92, weight: .heavy),
        .foregroundColor: accent,
        .paragraphStyle: paragraph
    ]
    NSString(string: "19%").draw(in: NSRect(x: 394, y: 666, width: 360, height: 92), withAttributes: displayAttrs)

    let equalsAttrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 108, weight: .black),
        .foregroundColor: NSColor.white,
        .paragraphStyle: paragraph
    ]
    NSString(string: "=").draw(in: NSRect(x: 598, y: 258, width: 238, height: 110), withAttributes: equalsAttrs)

    let keyAttrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 76, weight: .black),
        .foregroundColor: text,
        .paragraphStyle: paragraph
    ]
    NSString(string: "7").draw(in: NSRect(x: 188, y: 272, width: 160, height: 76), withAttributes: keyAttrs)
    NSString(string: "8").draw(in: NSRect(x: 394, y: 272, width: 160, height: 76), withAttributes: keyAttrs)
    NSString(string: "f").draw(in: NSRect(x: 188, y: 448, width: 160, height: 76), withAttributes: keyAttrs)
    NSString(string: "π").draw(in: NSRect(x: 394, y: 448, width: 160, height: 76), withAttributes: keyAttrs)

    image.unlockFocus()

    guard let tiff = image.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff),
          let png = rep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "Icon", code: 1)
    }
    try png.write(to: url)
}

try drawIcon(
    background: NSColor(calibratedRed: 0.08, green: 0.15, blue: 0.12, alpha: 1),
    accent: NSColor(calibratedRed: 0.12, green: 0.49, blue: 0.33, alpha: 1),
    text: NSColor(calibratedRed: 0.06, green: 0.14, blue: 0.11, alpha: 1),
    url: iconURL
)
try drawIcon(
    background: NSColor(calibratedRed: 0.03, green: 0.07, blue: 0.06, alpha: 1),
    accent: NSColor(calibratedRed: 0.18, green: 0.62, blue: 0.42, alpha: 1),
    text: NSColor(calibratedRed: 0.04, green: 0.11, blue: 0.09, alpha: 1),
    url: darkIconURL
)
try drawIcon(
    background: NSColor(calibratedRed: 0.09, green: 0.20, blue: 0.16, alpha: 1),
    accent: NSColor(calibratedRed: 0.96, green: 0.76, blue: 0.22, alpha: 1),
    text: NSColor(calibratedRed: 0.05, green: 0.10, blue: 0.08, alpha: 1),
    url: tintedIconURL
)
