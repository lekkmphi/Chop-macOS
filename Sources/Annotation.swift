import Cocoa

struct Style {
  var color: NSColor = NSColor(srgbRed: 0.95, green: 0.19, blue: 0.24, alpha: 1)
  var width: CGFloat = 5
  var arrow = 0
  var solid = false
  var alpha: CGFloat = 1
  var fontSize: CGFloat = 32
  var face = 0
  var bold = true
  var font: NSFont {
    let system = NSFont.systemFont(ofSize: fontSize, weight: bold ? .bold : .regular)
    let designs: [NSFontDescriptor.SystemDesign] = [.default, .rounded, .serif, .monospaced]
    guard let descriptor = system.fontDescriptor.withDesign(designs[face]) else { return system }
    return NSFont(descriptor: descriptor, size: fontSize) ?? system
  }
}

struct Annotation {
  let tool: Tool
  var points: [P]
  var style: Style
  var text: String
  var image: NSImage?
  var textLimit: CGFloat = 100_000
  var first: P { points[0] }
  var last: P { points[points.count - 1] }
  var lineWidth: CGFloat { style.width }
  var radius: CGFloat { max(14, lineWidth * 4) }
  var textAttributes: [NSAttributedString.Key: Any] {
    [.font: style.font, .foregroundColor: style.color]
  }
  var bounds: R {
    switch tool {
    case .number:
      return R(x: first.x - radius, y: first.y - radius, width: radius * 2, height: radius * 2)
    case .text:
      let size = (text as NSString).boundingRect(
        with: S(width: textLimit, height: .greatestFiniteMagnitude),
        options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: textAttributes
      ).size
      return R(origin: first, size: S(width: ceil(size.width), height: ceil(size.height)))
    case .pen:
      return points.reduce(R(origin: first, size: .zero)) { $0.union(R(origin: $1, size: .zero)) }
    default: return box(first, last)
    }
  }
  func shifted(_ dx: CGFloat, _ dy: CGFloat) -> Annotation {
    var copy = self
    copy.points = points.map { P(x: $0.x + dx, y: $0.y + dy) }
    return copy
  }
  func contains(_ p: P, margin: CGFloat) -> Bool {
    let tolerance = margin + lineWidth / 2
    let frame = bounds
    guard frame.insetBy(dx: -tolerance, dy: -tolerance).contains(p) else { return false }
    if [.pen, .arrow, .line, .ruler].contains(tool) {
      return zip(points, points.dropFirst()).contains { a, b in
        let dx = b.x - a.x
        let dy = b.y - a.y
        let t = max(
          0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / max(0.001, dx * dx + dy * dy)))
        return hypot(p.x - a.x - dx * t, p.y - a.y - dy * t) <= tolerance
      }
    }
    return true
  }
  func draw() {
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    let a = first
    let b = last
    let r = bounds
    let w = lineWidth
    let path = NSBezierPath()
    path.lineWidth = w
    path.lineCapStyle = .round
    path.lineJoinStyle = .round
    style.color.set()
    func caption(
      _ string: String, _ center: P, _ size: CGFloat, _ color: NSColor, _ pill: Bool = false
    ) {
      let title = NSAttributedString(
        string: string,
        attributes: [
          .font: NSFont.systemFont(ofSize: size, weight: .bold), .foregroundColor: color,
        ])
      let f = R(
        x: center.x - title.size().width / 2, y: center.y - title.size().height / 2,
        width: title.size().width, height: title.size().height)
      if pill {
        NSColor.black.withAlphaComponent(0.85).setFill()
        NSBezierPath(roundedRect: f.insetBy(dx: -8, dy: -3), xRadius: 6, yRadius: 6).fill()
      }
      title.draw(at: f.origin)
    }
    switch tool {
    case .rect, .oval:
      let shape =
        tool == .rect
        ? NSBezierPath(roundedRect: r, xRadius: min(w, r.width / 4), yRadius: min(w, r.height / 4))
        : NSBezierPath(ovalIn: r)
      shape.lineWidth = w
      if style.solid { shape.fill() } else { shape.stroke() }
    case .pen:
      path.move(to: a)
      for (p, q) in zip(points, points.dropFirst()) {
        let mid = P(x: (p.x + q.x) / 2, y: (p.y + q.y) / 2)
        path.curve(to: mid, controlPoint1: p, controlPoint2: p)
      }
      path.line(to: b)
      path.stroke()
    case .arrow, .line, .ruler:
      let distance = hypot(b.x - a.x, b.y - a.y)
      let angle = atan2(b.y - a.y, b.x - a.x)
      let length = min(distance * (style.arrow == 2 ? 0.42 : 0.65), w * 4.5 + 4)
      let filled = tool == .arrow && style.arrow != 1
      let inset = filled ? length * 0.65 : 0
      func along(_ point: P, _ angle: CGFloat, _ d: CGFloat) -> P {
        P(x: point.x + cos(angle) * d, y: point.y + sin(angle) * d)
      }
      path.move(to: along(a, angle, style.arrow == 2 ? inset : 0))
      path.line(to: along(b, angle, -inset))
      path.stroke()
      if tool == .arrow {
        func head(_ tip: P, _ direction: CGFloat) {
          let h = NSBezierPath()
          h.lineJoinStyle = .round
          h.lineCapStyle = .round
          h.lineWidth = filled ? max(1, w / 3) : w
          h.move(to: along(tip, direction - 0.44, -length))
          h.line(to: tip)
          h.line(to: along(tip, direction + 0.44, -length))
          if filled {
            h.line(to: along(tip, direction, -inset))
            h.close()
            h.fill()
          }
          h.stroke()
        }
        head(b, angle)
        if style.arrow == 2 { head(a, angle + .pi) }
      } else if tool == .ruler {
        caption(
          "\(Int(distance.rounded())) px", P(x: r.midX, y: r.midY), max(14, w * 4), .white, true)
      }
    case .number:
      let circle = NSBezierPath(ovalIn: r)
      circle.fill()
      NSColor.white.setStroke()
      circle.lineWidth = max(1, radius * 0.10)
      circle.stroke()
      let c = style.color.usingColorSpace(.sRGB) ?? .black
      let brightness = c.redComponent * 0.299 + c.greenComponent * 0.587 + c.blueComponent * 0.114
      caption(
        text, a, radius * min(1.14, 2.3 / CGFloat(max(1, text.count))),
        brightness > 0.65 ? .black : .white)
    case .text:
      (text as NSString).draw(
        with: R(x: a.x, y: a.y, width: textLimit, height: r.height),
        options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: textAttributes)
    case .cover, .highlight:
      style.color.withAlphaComponent(tool == .cover ? 1 : style.alpha).setFill()
      r.integral.fill()
    case .overlay:
      image?.draw(in: r, from: .zero, operation: .sourceOver, fraction: style.alpha)
    default: break
    }
  }
}

// Edits share the base bitmap until a pixel operation commits the composition.
struct Artwork {
  var base: NSImage
  var marks: [Annotation] = []
  var nextNumber = 1

  func composite() -> NSImage {
    guard !marks.isEmpty else { return base }
    return render(base.size) { frame in
      base.draw(in: frame)
      marks.forEach { $0.draw() }
    }
  }
}
