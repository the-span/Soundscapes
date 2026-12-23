import AppKit

// Render an album sleeve using the river panel and a vinyl record.
let source = NSImage(contentsOfFile: "Assets/Plate1.png")!
let dir = URL(fileURLWithPath: CommandLine.arguments[1])
for k in [16, 32, 128, 256, 512] {
  for factor in [1, 2] {
    let n = k * factor
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)!
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.scaleBy(x: CGFloat(n) / 1024, y: CGFloat(n) / 1024)
    let box = NSRect(x: 82, y: 82, width: 860, height: 860)
    let path = NSBezierPath(roundedRect: box, xRadius: 180, yRadius: 180)
    ctx.setShadow(
      offset: CGSize(width: 0, height: -10), blur: 21,
      color: NSColor.black.withAlphaComponent(0.32).cgColor)
    NSColor.white.setFill()
    path.fill()
    ctx.setShadow(offset: .zero, blur: 0, color: nil)
    path.addClip()
    let s = source.size
    source.draw(
      in: box,
      from: NSRect(
        x: s.width * 0.19, y: s.height * 0.51, width: s.height * 0.48, height: s.height * 0.48),
      operation: .sourceOver, fraction: 1)
    func circle(_ d: CGFloat) -> NSBezierPath {
      NSBezierPath(ovalIn: NSRect(x: 295 - d / 2, y: 303 - d / 2, width: d, height: d))
    }
    NSColor(calibratedRed: 0.06, green: 0.14, blue: 0.22, alpha: 1).setFill()
    circle(621).fill()
    for i in 0..<18 {
      NSColor.white.withAlphaComponent(i == 0 ? 0.9 : 0.22).setStroke()
      let c = circle(CGFloat(616 - 16 * i))
      c.lineWidth = i == 0 ? 6 : 2
      c.stroke()
    }
    NSColor(calibratedRed: 1, green: 0.78, blue: 0.47, alpha: 1).setFill()
    circle(254).fill()
    NSColor.black.setFill()
    circle(29).fill()
    NSGraphicsContext.restoreGraphicsState()
    let pathName = "icon_\(k)x\(k)" + (factor == 2 ? "@2x" : "") + ".png"
    try rep.representation(using: .png, properties: [:])!.write(
      to: dir.appendingPathComponent(pathName))
  }
}
