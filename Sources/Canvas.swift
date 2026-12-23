import Cocoa

enum Tool: Int, CaseIterable {
  case crop, arrow, line, pen, rect, oval, text, number, highlight, blur, pixel, erase, cover,
    ruler, pick, overlay
  var symbol: String {
    [
      "crop", "arrow.up.right", "line.diagonal", "pencil", "rectangle", "oval", "textformat",
      "number.circle", "highlighter", "drop.halffull", "squareshape.split.3x3", "eraser",
      "rectangle.fill", "ruler", "eyedropper", "photo.on.rectangle",
    ][rawValue]
  }
  var name: String {
    [
      tr("Cắt ảnh"), tr("Mũi tên"), tr("Đường thẳng"), tr("Bút"), tr("Khung"), tr("Elip"), tr("Chữ"), tr("Số thứ tự"), tr("Đánh dấu"),
      tr("Làm mờ"), tr("Ô vuông"), tr("Xoá bằng màu cạnh"), tr("Che kín"), tr("Đo khoảng cách"), tr("Lấy màu HEX"),
      tr("Chèn ảnh"),
    ][rawValue]
  }
  var key: String { Array("calpr otnhbxe zmiu".filter { $0 != " " }).map { String($0) }[rawValue] }
}
class Canvas: NSView {
  unowned var editor: Editor!
  var photo: NSImage!
  var tool = Tool.arrow
  var ink = NSColor.systemRed
  var weight: CGFloat = 5
  var points = [P]()
  var number = 1
  var overlay: NSImage?
  var label = ""
  override var acceptsFirstResponder: Bool { true }
  override func resetCursorRects() { addCursorRect(bounds, cursor: .crosshair) }
  override func draw(_ dirtyRect: R) {
    NSGraphicsContext.current?.imageInterpolation = .none
    photo.draw(in: bounds)
    if !points.isEmpty { paint(false) }
  }
  func paint(_ commit: Bool) {
    guard let a = points.first, let b = points.last else { return }
    let r = box(a, b).integral.intersection(bounds)
    let dx = b.x - a.x
    let dy = b.y - a.y
    ink.set()
    let path = NSBezierPath()
    path.lineWidth = weight
    path.lineJoinStyle = .round
    path.lineCapStyle = .round
    func stroke(_ p: NSBezierPath) {
      p.lineWidth = weight
      p.stroke()
    }
    func write(_ str: String, _ center: P, _ font: CGFloat, _ fg: NSColor, _ bg: NSColor? = nil) {
      let s = NSAttributedString(
        string: str, attributes: [.font: NSFont.boldSystemFont(ofSize: font), .foregroundColor: fg])
      let frame = R(
        x: center.x - s.size().width / 2, y: center.y - s.size().height / 2, width: s.size().width,
        height: s.size().height)
      if let bg {
        bg.setFill()
        NSBezierPath(roundedRect: frame.insetBy(dx: -7, dy: -3), xRadius: 5, yRadius: 5).fill()
      }
      s.draw(at: frame.origin)
    }
    switch tool {
    case .rect: stroke(NSBezierPath(rect: r))
    case .oval: stroke(NSBezierPath(ovalIn: r))
    case .pen:
      path.move(to: a)
      for p in points { path.line(to: p) }
      path.stroke()
    case .arrow, .line, .ruler:
      path.move(to: a)
      path.line(to: b)
      path.stroke()
      if tool == .arrow {
        let t = atan2(dy, dx)
        let l = min(hypot(dx, dy) * 0.6, weight * 5)
        for angle in [t - 0.48, t + 0.48] {
          path.move(to: b)
          path.line(to: P(x: b.x - l * cos(angle), y: b.y - l * sin(angle)))
        }
        path.stroke()
      }
      if tool == .ruler {
        write(
          "\(Int(hypot(dx,dy).rounded())) px", P(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2),
          max(14, weight * 4), .white, .black)
      }
    case .number:
      let rad = max(14, weight * 4)
      NSBezierPath(ovalIn: R(x: a.x - rad, y: a.y - rad, width: 2 * rad, height: 2 * rad)).fill()
      write(String(number), a, rad * 1.15, .white)
    case .text:
      (label as NSString).draw(
        at: a,
        withAttributes: [
          .font: NSFont.boldSystemFont(ofSize: max(14, weight * 6)), .foregroundColor: ink,
        ])
    case .cover:
      ink.withAlphaComponent(1).setFill()
      r.fill()
    case .highlight:
      ink.withAlphaComponent(0.35).setFill()
      r.fill()
    case .overlay:
      overlay?.draw(
        in: r, from: .zero, operation: .sourceOver, fraction: editor.opacity.doubleValue)
    case .erase:
      photo.color(P(x: r.minX - 1, y: r.midY)).setFill()
      r.fill()
    case .blur, .pixel, .crop:
      if !commit {
        NSColor.systemBlue.withAlphaComponent(0.25).setFill()
        r.fill()
        NSColor.systemBlue.set()
        NSBezierPath(rect: r).stroke()
        return
      }
      let input = CIImage(cgImage: photo.part(r).bitmap.cgImage!)
      let output =
        tool == .blur
        ? input.clampedToExtent().applyingFilter(
          "CIGaussianBlur", parameters: [kCIInputRadiusKey: weight * 3])
        : input.clampedToExtent().applyingFilter(
          "CIPixellate", parameters: [kCIInputScaleKey: weight * 4])
      if let cg = CIContext().createCGImage(output, from: input.extent) {
        NSGraphicsContext.current!.cgContext.draw(cg, in: r)
      }
    case .pick: break
    }
  }
  func point(_ e: NSEvent) -> P {
    let p = convert(e.locationInWindow, from: nil)
    return P(x: min(bounds.width, max(0, p.x)), y: min(bounds.height, max(0, p.y)))
  }
  override func mouseDown(with e: NSEvent) {
    let p = point(e)
    if tool == .pick {
      let c = photo.color(p)
      copyText(c.hex)
      editor.well.color = c
      ink = c
      editor.note(tr("Đã chép ") + c.hex)
      return
    }
    if tool == .text {
      guard let t = ask(tr("Nhập chú thích"), ""), !t.isEmpty else { return }
      label = t
    }
    points = [p]
    needsDisplay = true
    if tool == .text || tool == .number { finish() }
  }
  override func mouseDragged(with e: NSEvent) {
    guard let a = points.first else { return }
    var p = point(e)
    if e.modifierFlags.contains(.shift) && [.line, .arrow, .ruler].contains(tool) {
      if abs(p.x - a.x) > abs(p.y - a.y) { p.y = a.y } else { p.x = a.x }
    }
    if tool == .pen { points.append(p) } else { points = [a, p] }
    let r = box(a, p)
    editor.note("\(Int(r.width)) × \(Int(r.height)) px")
    needsDisplay = true
  }
  override func mouseUp(with e: NSEvent) {
    if !points.isEmpty {
      mouseDragged(with: e)
      finish()
    }
  }
  func finish() {
    defer {
      points = []
      needsDisplay = true
    }
    let r = box(points.first!, points.last!).integral.intersection(bounds)
    if ![.text, .number, .line, .arrow, .ruler, .pen].contains(tool)
      && (r.width < 1 || r.height < 1 || r.isNull)
    {
      return
    }
    let result =
      tool == .crop
      ? photo.part(r)
      : render(photo.size) {
        self.photo.draw(in: $0)
        paint(true)
      }
    editor.replace(result, increment: tool == .number)
  }
  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    for area in trackingAreas { removeTrackingArea(area) }
    addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect], owner: self))
  }
  override func mouseMoved(with e: NSEvent) {
    guard tool == .pick else { return }
    let p = point(e)
    editor.note("X \(Int(p.x))   Y \(max(0,Int(bounds.height)-1-Int(p.y)))   ·   " + photo.color(p).hex + tr("   ·   Bấm để chép"))
  }
  override func rightMouseDragged(with e: NSEvent) {
    let clip = editor.scroll.contentView
    let scale = editor.scroll.magnification
    clip.scroll(to: P(x: clip.bounds.minX - e.deltaX / scale, y: clip.bounds.minY + e.deltaY / scale))
    editor.scroll.reflectScrolledClipView(clip)
  }
  override func keyDown(with e: NSEvent) {
    let s = e.charactersIgnoringModifiers?.lowercased()
    if e.keyCode == 53 {
      points = []
      needsDisplay = true
      return
    }
    if let t = Tool.allCases.first(where: { $0.key == s }) {
      editor.choose(t)
      return
    }
    super.keyDown(with: e)
  }
}
