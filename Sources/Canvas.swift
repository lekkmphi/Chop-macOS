import Cocoa

enum Tool: Int, CaseIterable {
  case crop, arrow, line, pen, rect, oval, text, number, highlight, blur, pixel, erase, cover,
    ruler, pick, overlay, select
  var symbol: String {
    [
      "crop", "arrow.up.right", "line.diagonal", "pencil", "rectangle", "oval", "textformat",
      "number.circle", "highlighter", "drop.halffull", "squareshape.split.3x3", "eraser",
      "rectangle.fill", "ruler", "eyedropper", "photo.on.rectangle", "cursorarrow",
    ][rawValue]
  }
  var name: String {
    [
      tr("Cắt ảnh"), tr("Mũi tên"), tr("Đường thẳng"), tr("Bút"), tr("Khung"), tr("Elip"),
      tr("Chữ"), tr("Số thứ tự"), tr("Đánh dấu"),
      tr("Làm mờ"), tr("Ô vuông"), tr("Xoá bằng màu cạnh"), tr("Che kín"), tr("Đo khoảng cách"),
      tr("Lấy màu HEX"),
      tr("Chèn ảnh"), tr("Chọn"),
    ][rawValue]
  }
  var key: String { Array("calpr otnhbxe zmiuv".filter { $0 != " " }).map { String($0) }[rawValue] }
}
class Canvas: NSView {
  unowned var editor: Editor!
  var photo: NSImage!
  var tool = Tool.arrow
  var style = Style()
  var points = [P]()
  var overlay: NSImage?
  var label = ""
  var inlineText: InlineText?
  var selected: Int?
  var crop: R?
  private var start: P?
  private var originalCrop: R?
  private var anchor: P?
  private var movePreview: Annotation?
  private var resizeHandle: Int?
  private var space = false
  private var panning = false

  var currentTool: Tool {
    if let selected { return editor.artwork.marks[selected].tool }
    return tool
  }
  var draft: Annotation {
    Annotation(
      tool: tool, points: points, style: style,
      text: tool == .number ? String(editor.artwork.nextNumber) : label,
      image: tool == .overlay ? overlay : nil)
  }
  override var acceptsFirstResponder: Bool { true }
  override func resetCursorRects() {
    let cursor: NSCursor =
      space ? .openHand : tool == .select ? .arrow : tool == .text ? .iBeam : .crosshair
    addCursorRect(bounds, cursor: cursor)
  }
  private var unit: CGFloat { 1 / editor.scroll.magnification }
  private func corners(_ r: R) -> [P] {
    [
      P(x: r.minX, y: r.minY), P(x: r.minX, y: r.maxY), P(x: r.maxX, y: r.minY),
      P(x: r.maxX, y: r.maxY),
    ]
  }
  private func handles(_ mark: Annotation) -> [P] {
    switch mark.tool {
    case .arrow, .line, .ruler: return [mark.first, mark.last]
    case .rect, .oval, .cover, .highlight, .overlay: return corners(mark.bounds)
    default: return []
    }
  }
  private func outline(_ rect: R, cropping: Bool, grips: [P] = []) {
    let u = unit
    if cropping {
      let shade = NSBezierPath(rect: bounds)
      shade.append(NSBezierPath(rect: rect))
      shade.windingRule = .evenOdd
      NSColor.black.withAlphaComponent(0.52).setFill()
      shade.fill()
      let grid = NSBezierPath()
      grid.lineWidth = u * 0.75
      for part in [CGFloat(1) / 3, CGFloat(2) / 3] {
        let x = rect.minX + part * rect.width
        let y = rect.minY + part * rect.height
        grid.move(to: P(x: x, y: rect.minY))
        grid.line(to: P(x: x, y: rect.maxY))
        grid.move(to: P(x: rect.minX, y: y))
        grid.line(to: P(x: rect.maxX, y: y))
      }
      NSColor.white.withAlphaComponent(0.75).setStroke()
      grid.stroke()
    }
    let path = NSBezierPath(rect: rect)
    NSColor.white.setStroke()
    path.lineWidth = 2.5 * u
    path.stroke()
    NSColor.systemTeal.setStroke()
    path.lineWidth = 1.25 * u
    path.stroke()
    if cropping || !grips.isEmpty {
      for c in (cropping ? corners(rect) : grips) {
        let dot = NSBezierPath(
          ovalIn: R(x: c.x - 4 * u, y: c.y - 4 * u, width: 8 * u, height: 8 * u))
        dot.lineWidth = 1.5 * u
        NSColor.white.setFill()
        dot.fill()
        dot.stroke()
      }
    }
  }
  override func draw(_ dirtyRect: R) {
    NSGraphicsContext.current?.imageInterpolation = editor.scroll.magnification >= 1 ? .none : .high
    if movePreview != nil || inlineText?.markIndex != nil {
      editor.artwork.base.draw(in: bounds)
      for (i, mark) in editor.artwork.marks.enumerated() where inlineText?.markIndex != i {
        if selected == i, let movePreview { movePreview.draw() } else { mark.draw() }
      }
    } else {
      photo.draw(in: bounds)
    }
    if let inlineText {
      outline(inlineText.frame.insetBy(dx: -3 * unit, dy: -2 * unit), cropping: false)
    } else if let selected {
      let mark = movePreview ?? editor.artwork.marks[selected]
      let grips = handles(mark)
      let padding = grips.count == 4 ? 0 : 5 * unit + mark.lineWidth / 2
      outline(mark.bounds.insetBy(dx: -padding, dy: -padding), cropping: false, grips: grips)
    }
    if let crop { outline(crop, cropping: true) }
    if !points.isEmpty {
      switch tool {
      case .blur, .pixel, .erase:
        let r = draft.bounds
        NSColor.systemTeal.withAlphaComponent(0.24).setFill()
        r.fill()
        outline(r, cropping: false)
      default: draft.draw()
      }
    }
  }
  func clearInteraction() {
    points = []
    crop = nil
    anchor = nil
    originalCrop = nil
    start = nil
    selected = nil
    movePreview = nil
    resizeHandle = nil
    needsDisplay = true
  }
  func select(_ index: Int?) {
    selected = index
    if let index { style = editor.artwork.marks[index].style }
    editor.refreshControls()
    needsDisplay = true
  }
  func updateSelected(_ transform: (inout Annotation) -> Void) {
    guard let selected else { return }
    var next = editor.artwork
    transform(&next.marks[selected])
    editor.commit(next, selecting: selected)
  }
  func deleteSelected() {
    guard let selected else { return }
    var next = editor.artwork
    next.marks.remove(at: selected)
    editor.commit(next)
  }
  func duplicateSelected() {
    guard let selected else { return }
    var next = editor.artwork
    next.marks.append(next.marks[selected].shifted(12 * unit, -12 * unit))
    editor.commit(next, selecting: next.marks.count - 1)
  }
  func editText() {
    guard let selected, currentTool == .text, inlineText == nil else { return }
    beginText(at: editor.artwork.marks[selected].first, index: selected)
  }
  func acceptCrop() {
    guard let crop, !crop.isEmpty else { return }
    editor.replace(photo.part(crop))
  }
  func point(_ e: NSEvent) -> P {
    let p = convert(e.locationInWindow, from: nil)
    // Converting through a magnified clip view can put integer edges a few ulps off.
    func snap(_ v: CGFloat) -> CGFloat { abs(v - v.rounded()) < 0.00001 ? v.rounded() : v }
    return P(x: min(bounds.width, max(0, snap(p.x))), y: min(bounds.height, max(0, snap(p.y))))
  }
  override func mouseDown(with e: NSEvent) {
    if inlineText != nil {
      finishText()
      if tool == .text { return }
    }
    window?.makeFirstResponder(self)
    if space {
      panning = true
      NSCursor.closedHand.set()
      return
    }
    let p = point(e)
    switch tool {
    case .pick:
      let color = photo.color(p)
      copyText(color.hex)
      editor.setColor(color)
      editor.note(tr("Đã chép ") + color.hex)
      return
    case .crop:
      start = p
      if let crop,
        let i = corners(crop).firstIndex(where: { hypot($0.x - p.x, $0.y - p.y) <= 10 * unit })
      {
        anchor = corners(crop)[3 - i]
      } else if let crop, crop.contains(p) {
        if e.clickCount == 2 {
          acceptCrop()
          return
        }
        originalCrop = crop
      } else {
        anchor = p
        crop = nil
        editor.cropChanged()
      }
      return
    case .select:
      resizeHandle = nil
      if let selected,
        let index = handles(editor.artwork.marks[selected]).firstIndex(where: {
          hypot($0.x - p.x, $0.y - p.y) <= 8 * unit
        })
      {
        resizeHandle = index
        start = p
        return
      }
      let hit = editor.artwork.marks.lastIndex(where: { $0.contains(p, margin: 6 * unit) })
      select(hit)
      start = p
      if e.clickCount == 2 && currentTool == .text { editText() }
      return
    case .text:
      let index = editor.artwork.marks.lastIndex {
        $0.tool == .text && $0.contains(p, margin: 2 * unit)
      }
      beginText(at: p, index: index)
      return
    default: break
    }
    points = [p]
    needsDisplay = true
    if tool == .number { finish() }
  }
  private func dragCrop(to p: P) {
    if let old = originalCrop, let start {
      let x = min(bounds.width - old.width, max(0, old.minX + p.x - start.x))
      let y = min(bounds.height - old.height, max(0, old.minY + p.y - start.y))
      crop = R(origin: P(x: x.rounded(), y: y.rounded()), size: old.size)
    } else if let anchor {
      let r = box(anchor, p).integral.intersection(bounds)
      crop = r.width >= 1 && r.height >= 1 && !r.isNull ? r : nil
    }
    editor.cropChanged()
    needsDisplay = true
  }
  override func mouseDragged(with e: NSEvent) {
    if panning {
      rightMouseDragged(with: e)
      return
    }
    var p = point(e)
    if tool == .crop {
      dragCrop(to: p)
      return
    }
    if tool == .select, let selected, let start {
      var mark = editor.artwork.marks[selected]
      if let index = resizeHandle {
        let grips = handles(mark)
        if grips.count == 2 {
          let fixed = grips[1 - index]
          if e.modifierFlags.contains(.shift) {
            if abs(p.x - fixed.x) > abs(p.y - fixed.y) { p.y = fixed.y } else { p.x = fixed.x }
          }
          guard p != fixed else { return }
          mark.points[index] = p
        } else {
          let fixed = grips[3 - index]
          let dx = p.x - fixed.x
          let dy = p.y - fixed.y
          guard abs(dx) >= 1 && abs(dy) >= 1 else { return }
          if e.modifierFlags.contains(.shift) {
            let ratio = mark.bounds.width / max(mark.bounds.height, 0.001)
            let height = min(abs(dx) / ratio, abs(dy))
            p = P(
              x: fixed.x + (dx < 0 ? -1 : 1) * height * ratio,
              y: fixed.y + (dy < 0 ? -1 : 1) * height)
          }
          mark.points = [fixed, p]
        }
        movePreview = mark
        editor.note("\(Int(mark.bounds.width)) × \(Int(mark.bounds.height)) px")
        needsDisplay = true
        return
      }
      let f = mark.bounds
      let dx = max(-f.maxX + 1, min(bounds.width - f.minX - 1, p.x - start.x))
      let dy = max(-f.maxY + 1, min(bounds.height - f.minY - 1, p.y - start.y))
      movePreview = mark.shifted(dx, dy)
      needsDisplay = true
      return
    }
    guard let a = points.first else { return }
    let dx = p.x - a.x
    let dy = p.y - a.y
    if e.modifierFlags.contains(.shift) {
      if [.line, .arrow, .ruler].contains(tool) {
        if abs(dx) > abs(dy) { p.y = a.y } else { p.x = a.x }
      } else if [.rect, .oval, .overlay].contains(tool) {
        let ratio = tool == .overlay ? (overlay!.size.width / overlay!.size.height) : 1
        let h = min(abs(dx) / ratio, abs(dy))
        p = P(x: a.x + (dx < 0 ? -1 : 1) * h * ratio, y: a.y + (dy < 0 ? -1 : 1) * h)
      }
    }
    if tool == .pen { points.append(p) } else { points = [a, p] }
    let r = box(a, p)
    editor.note("\(Int(r.width)) × \(Int(r.height)) px")
    needsDisplay = true
  }
  override func mouseUp(with e: NSEvent) {
    if panning {
      panning = false
      window?.invalidateCursorRects(for: self)
      return
    }
    if tool == .crop {
      dragCrop(to: point(e))
      anchor = nil
      originalCrop = nil
      start = nil
    } else if let preview = movePreview {
      updateSelected { $0 = preview }
    } else if tool == .select {
      start = nil
      resizeHandle = nil
    } else if !points.isEmpty {
      mouseDragged(with: e)
      finish()
    }
  }
  func finish() {
    guard let a = points.first, let b = points.last else { return }
    defer {
      points = []
      needsDisplay = true
    }
    let r = box(a, b).integral.intersection(bounds)
    if [.line, .arrow, .ruler].contains(tool) && a == b { return }
    if ![.line, .arrow, .ruler, .pen, .number, .text].contains(tool) && r.isEmpty { return }
    switch tool {
    case .crop: editor.replace(photo.part(r))
    case .select, .pick: return
    case .blur, .pixel, .erase:
      let source = photo!
      let result = render(source.size) { frame in
        source.draw(in: frame)
        if tool == .erase {
          source.color(P(x: r.minX - 1, y: r.midY)).setFill()
          r.fill()
        } else {
          let input = CIImage(cgImage: source.part(r).bitmap.cgImage!)
          let output =
            tool == .blur
            ? input.clampedToExtent().applyingFilter(
              "CIGaussianBlur", parameters: [kCIInputRadiusKey: style.width * 3])
            : input.clampedToExtent().applyingFilter(
              "CIPixellate", parameters: [kCIInputScaleKey: style.width * 4])
          if let cg = CIContext().createCGImage(output, from: input.extent) {
            NSGraphicsContext.current!.cgContext.draw(cg, in: r)
          }
        }
      }
      editor.replace(result)
    default:
      var next = editor.artwork
      next.marks.append(draft)
      if tool == .number { next.nextNumber += 1 }
      editor.commit(next)
    }
  }
  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    for area in trackingAreas { removeTrackingArea(area) }
    addTrackingArea(
      NSTrackingArea(
        rect: .zero, options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect], owner: self))
  }
  override func mouseMoved(with e: NSEvent) {
    guard tool == .pick else { return }
    let p = point(e)
    editor.note(
      "X \(Int(p.x))   Y \(max(0,Int(bounds.height)-1-Int(p.y)))   ·   " + photo.color(p).hex
        + tr("   ·   Bấm để chép"))
  }
  override func rightMouseDragged(with e: NSEvent) {
    let clip = editor.scroll.contentView
    let scale = editor.scroll.magnification
    clip.scroll(
      to: P(x: clip.bounds.minX - e.deltaX / scale, y: clip.bounds.minY + e.deltaY / scale))
    editor.scroll.reflectScrolledClipView(clip)
  }
  override func resignFirstResponder() -> Bool {
    space = false
    panning = false
    return super.resignFirstResponder()
  }
  override func keyUp(with e: NSEvent) {
    if e.keyCode == 49 {
      space = false
      window?.invalidateCursorRects(for: self)
    } else {
      super.keyUp(with: e)
    }
  }
  override func keyDown(with e: NSEvent) {
    switch e.keyCode {
    case 49:
      space = true
      window?.invalidateCursorRects(for: self)
      return
    case 53:
      clearInteraction()
      editor.refreshControls()
      return
    case 51, 117:
      deleteSelected()
      return
    case 36, 76:
      if tool == .crop { acceptCrop() } else { editText() }
      return
    case 123...126 where selected != nil:
      let d: CGFloat = e.modifierFlags.contains(.shift) ? 10 : 1
      let x = e.keyCode == 123 ? -d : e.keyCode == 124 ? d : 0
      let y = e.keyCode == 125 ? -d : e.keyCode == 126 ? d : 0
      updateSelected { $0 = $0.shifted(x, y) }
      return
    default: break
    }
    if let t = Tool.allCases.first(where: { $0.key == e.charactersIgnoringModifiers?.lowercased() })
    {
      editor.choose(t)
    } else {
      super.keyDown(with: e)
    }
  }
}
