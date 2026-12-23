import Cocoa

let dir = "Chop.iconset"
try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
for n in [16, 32, 128, 256, 512] {
  for k in 1...2 {
    let w = n * k
    let b = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: w, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: b)!
    let c = NSGraphicsContext.current!.cgContext
    c.scaleBy(x: CGFloat(w) / 1024, y: CGFloat(w) / 1024)
    let p = NSBezierPath(
      roundedRect: NSRect(x: 80, y: 80, width: 864, height: 864), xRadius: 202, yRadius: 202)
    NSGradient(
      starting: NSColor(srgbRed: 0.02, green: 0.22, blue: 0.34, alpha: 1),
      ending: NSColor(srgbRed: 0.01, green: 0.69, blue: 0.66, alpha: 1))!.draw(in: p, angle: 62)
    NSColor.white.setStroke()
    for _ in 0..<4 {
      let q = NSBezierPath()
      q.lineWidth = 54
      q.lineCapStyle = .round
      q.move(to: .init(x: 232, y: 403))
      q.line(to: .init(x: 232, y: 312))
      q.curve(
        to: .init(x: 312, y: 232), controlPoint1: .init(x: 232, y: 257),
        controlPoint2: .init(x: 257, y: 232))
      q.line(to: .init(x: 403, y: 232))
      q.stroke()
      c.translateBy(x: 1024, y: 0)
      c.rotate(by: .pi / 2)
    }
    let bolt = NSBezierPath()
    bolt.move(to: .init(x: 601, y: 799))
    for (x, y) in [(327, 469), (491, 469), (424, 225), (698, 560), (532, 560)] {
      bolt.line(to: .init(x: x, y: y))
    }
    bolt.close()
    NSColor(srgbRed: 1, green: 0.87, blue: 0.31, alpha: 1).set()
    bolt.lineJoinStyle = .round
    bolt.lineWidth = 24
    bolt.fill()
    bolt.stroke()
    try b.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: "\(dir)/icon_\(n)x\(n)\(k==2 ? "@2x":"").png"))
  }
}
func chunk(_ type: String, _ data: Data) -> Data {
  var length = UInt32(data.count + 8).bigEndian
  return Data(type.utf8) + Data(bytes: &length, count: 4) + data
}
var icons = Data()
for (name, size) in [
  ("icp4", "16"), ("icp5", "32"), ("icp6", "32@2x"), ("ic07", "128"), ("ic08", "256"),
  ("ic09", "512"), ("ic10", "512@2x"),
] {
  let number = size.split(separator: "@")[0]
  icons.append(
    chunk(
      name, try Data(contentsOf: URL(fileURLWithPath: "Chop.iconset/icon_\(number)x\(size).png"))))
}
try chunk("icns", icons).write(to: URL(fileURLWithPath: "Chop.icns"))
