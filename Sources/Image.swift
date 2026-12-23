import Cocoa
import Vision

typealias R = NSRect
typealias P = NSPoint
typealias S = NSSize
func box(_ a: P, _ b: P) -> R {
  R(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y))
}
func render(_ size: S, _ draw: (R) -> Void) -> NSImage {
  let w = Int(size.width)
  let h = Int(size.height)
  let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: w * 4,
    bitsPerPixel: 32)!
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)!
  NSGraphicsContext.current?.imageInterpolation = .high
  draw(R(origin: .zero, size: rep.size))
  NSGraphicsContext.restoreGraphicsState()
  let image = NSImage(size: rep.size)
  image.addRepresentation(rep)
  return image
}
extension NSImage {
  var area: R { R(origin: .zero, size: size) }
  var bitmap: NSBitmapImageRep { representations[0] as! NSBitmapImageRep }
  func pixels() -> NSImage? {
    guard let cg = cgImage(forProposedRect: nil, context: nil, hints: nil),
      cg.width * cg.height <= 60_000_000
    else { return nil }
    return render(S(width: cg.width, height: cg.height)) {
      NSGraphicsContext.current!.cgContext.draw(cg, in: $0)
    }
  }
  func part(_ rect: R) -> NSImage {
    render(rect.size) { self.draw(in: $0, from: rect, operation: .copy, fraction: 1) }
  }
  func color(_ p: P) -> NSColor {
    bitmap.colorAt(
      x: max(0, min(Int(size.width) - 1, Int(p.x))),
      y: max(0, min(Int(size.height) - 1, Int(size.height) - 1 - Int(p.y))))?.usingColorSpace(.sRGB)
      ?? .black
  }
  func join(_ next: NSImage, vertical: Bool = true, drop: CGFloat = 0) -> NSImage? {
    let a = size
    let b = next.size
    let s =
      vertical
      ? S(width: max(a.width, b.width), height: a.height + b.height - drop)
      : S(width: a.width + b.width, height: max(a.height, b.height))
    guard s.width * s.height <= 60_000_000 else { return nil }
    return render(s) { r in
      self.draw(at: P(x: 0, y: r.height - a.height), from: .zero, operation: .copy, fraction: 1)
      next.draw(
        at: P(x: vertical ? 0 : a.width, y: vertical ? 0 : r.height - b.height),
        from: R(x: 0, y: 0, width: b.width, height: b.height - drop), operation: .copy, fraction: 1)
    }
  }
  func backdrop(_ color: NSColor?) -> NSImage? {
    let pad = max(24, round(size.width * 0.065))
    let s = S(width: size.width + 2 * pad, height: size.height + 2 * pad)
    guard s.width * s.height <= 60_000_000 else { return nil }
    return render(s) { r in
      if let color {
        color.setFill()
        r.fill()
      } else {
        NSGradient(colors: [.systemIndigo, .systemTeal, .systemMint])!.draw(in: r, angle: 32)
      }
      let path = NSBezierPath(
        roundedRect: r.insetBy(dx: pad, dy: pad), xRadius: pad / 4, yRadius: pad / 4)
      NSGraphicsContext.saveGraphicsState()
      let shadow = NSShadow()
      shadow.shadowBlurRadius = pad / 2
      shadow.shadowOffset = S(width: 0, height: -pad / 5)
      shadow.shadowColor = NSColor.black.withAlphaComponent(0.45)
      shadow.set()
      NSColor.white.setFill()
      path.fill()
      NSGraphicsContext.restoreGraphicsState()
      path.addClip()
      self.draw(in: path.bounds)
    }
  }
  func recognize() throws -> String {
    let t = VNRecognizeTextRequest()
    let q = VNDetectBarcodesRequest()
    t.recognitionLevel = .accurate
    let langs = try t.supportedRecognitionLanguages()
    t.recognitionLanguages = ["vi-VN", "en-US"].filter { langs.contains($0) }
    t.automaticallyDetectsLanguage = true
    try VNImageRequestHandler(cgImage: bitmap.cgImage!).perform([t, q])
    return
      ((q.results ?? []).compactMap { $0.payloadStringValue }
      + (t.results ?? []).compactMap { $0.topCandidates(1).first?.string }).joined(separator: "\n")
  }
}
extension NSColor {
  var hex: String {
    String(
      format: "#%02X%02X%02X", Int(round(redComponent * 255)), Int(round(greenComponent * 255)),
      Int(round(blueComponent * 255)))
  }
}
// Compare sampled scanlines, ignoring narrow margins and stationary browser chrome.
func displacement(_ a: NSImage, _ b: NSImage) -> Int? {
  guard a.size == b.size else { return nil }
  let w = Int(a.size.width)
  let h = Int(a.size.height)
  let u = a.bitmap.bitmapData!
  let v = b.bitmap.bitmapData!
  func error(_ d: Int) -> Int {
    let edge = (h - d) / 10
    var sum = 0
    var n = 0
    for y in stride(from: edge, to: h - d - edge, by: max(1, (h - d) / 40)) {
      for x in stride(from: w / 12, to: w - w / 12, by: max(1, w / 31)) {
        let i = (y * w + x) * 4
        let j = i + d * w * 4
        for k in 0..<3 { sum += abs(Int(u[j + k]) - Int(v[i + k])) }
        n += 3
      }
    }
    return sum * 100 / max(1, n)
  }
  var score = error(0)
  var best = 0
  if score < 30 { return 0 }
  for d in 1...max(1, h * 2 / 3) {
    let e = error(d)
    if e < score {
      best = d
      score = e
    }
    if e == 0 { break }
  }
  return score < 350 && best > 0 ? best : nil
}
