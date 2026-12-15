import AppKit

let path = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: path, withIntermediateDirectories: true)
func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> NSColor {
  NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: 1)
}
for base in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let n = base * scale
    let bmp = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    let context = NSGraphicsContext(bitmapImageRep: bmp)!
    NSGraphicsContext.current = context
    context.cgContext.scaleBy(x: CGFloat(n) / 1024, y: CGFloat(n) / 1024)
    let plate = NSBezierPath(
      roundedRect: NSRect(x: 96, y: 96, width: 832, height: 832), xRadius: 191, yRadius: 191)
    plate.addClip()
    NSGradient(colors: [color(255, 154, 138), color(153, 111, 241), color(41, 46, 129)])!.draw(
      in: plate, angle: 80)
    let ridge = NSBezierPath()
    ridge.move(to: NSPoint(x: 40, y: 140))
    ridge.line(to: NSPoint(x: 40, y: 575))
    ridge.curve(
      to: NSPoint(x: 990, y: 417), controlPoint1: NSPoint(x: 387, y: 609),
      controlPoint2: NSPoint(x: 507, y: 108))
    ridge.line(to: NSPoint(x: 990, y: 0))
    ridge.line(to: NSPoint(x: 40, y: 0))
    ridge.close()
    color(99, 64, 188).withAlphaComponent(0.60).setFill()
    ridge.fill()
    let near = NSBezierPath()
    near.move(to: NSPoint(x: 40, y: 260))
    near.curve(
      to: NSPoint(x: 990, y: 560), controlPoint1: NSPoint(x: 380, y: 50),
      controlPoint2: NSPoint(x: 590, y: 542))
    near.line(to: NSPoint(x: 990, y: 0))
    near.line(to: NSPoint(x: 40, y: 0))
    near.close()
    NSGradient(starting: color(23, 29, 83), ending: color(77, 64, 161))!.draw(in: near, angle: 40)
    let player = NSBezierPath()
    player.move(to: NSPoint(x: 385, y: 686))
    player.curve(
      to: NSPoint(x: 436, y: 716), controlPoint1: NSPoint(x: 385, y: 717),
      controlPoint2: NSPoint(x: 411, y: 731))
    player.line(to: NSPoint(x: 721, y: 545))
    player.curve(
      to: NSPoint(x: 721, y: 479), controlPoint1: NSPoint(x: 749, y: 528),
      controlPoint2: NSPoint(x: 749, y: 496))
    player.line(to: NSPoint(x: 436, y: 308))
    player.curve(
      to: NSPoint(x: 385, y: 338), controlPoint1: NSPoint(x: 411, y: 293),
      controlPoint2: NSPoint(x: 385, y: 307))
    player.close()
    NSColor.white.setFill()
    player.fill()
    NSGraphicsContext.restoreGraphicsState()
    let name = "icon_\(base)x\(base)" + (scale == 2 ? "@2x" : "") + ".png"
    try bmp.representation(using: .png, properties: [:])!.write(
      to: path.appendingPathComponent(name))
  }
}
