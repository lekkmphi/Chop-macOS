import Cocoa
import UniformTypeIdentifiers

func alert(_ message: String) {
  NSApp.activate(ignoringOtherApps: true)
  let a = NSAlert()
  a.messageText = message
  a.runModal()
}
func ask(_ title: String, _ value: String) -> String? {
  let a = NSAlert()
  a.messageText = title
  let field = NSTextField(string: value)
  field.frame = R(x: 0, y: 0, width: 300, height: 26)
  a.accessoryView = field
  a.window.initialFirstResponder = field
  a.addButton(withTitle: tr("Áp dụng"))
  a.addButton(withTitle: tr("Huỷ"))
  return a.runModal() == .alertFirstButtonReturn ? field.stringValue : nil
}
@discardableResult
func copyText(_ text: String, to pb: NSPasteboard = .general) -> Bool {
  pb.clearContents()
  return pb.setString(text, forType: .string)
}
func loadPhoto() -> NSImage? {
  let p = NSOpenPanel()
  p.allowedContentTypes = [.image]
  guard p.runModal() == .OK, let url = p.url else { return nil }
  return NSImage(contentsOf: url)?.pixels()
}
class ActionButton: NSButton {
  var run: () -> Void = {}
  convenience init(_ title: String, _ symbol: String = "", _ block: @escaping () -> Void) {
    self.init(frame: .zero)
    self.title = title
    run = block
    target = self
    action = #selector(fire)
    bezelStyle = .rounded
    if !symbol.isEmpty {
      image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)
      imagePosition = title.isEmpty ? .imageOnly : .imageLeading
    }
  }
  @objc func fire() { run() }
}
func row(_ items: [NSView], gap: CGFloat = 8) -> NSStackView {
  let s = NSStackView(views: items)
  s.spacing = gap
  s.alignment = .centerY
  return s
}
func width(_ v: NSView, _ n: CGFloat) {
  v.widthAnchor.constraint(equalToConstant: n).isActive = true
}
class CenterClip: NSClipView {
  override func constrainBoundsRect(_ proposedBounds: R) -> R {
    var r = super.constrainBoundsRect(proposedBounds)
    if let f = documentView?.frame {
      if f.width < r.width { r.origin.x = (f.width - r.width) / 2 }
      if f.height < r.height { r.origin.y = (f.height - r.height) / 2 }
    }
    return r
  }
}
class Editor: NSWindow, NSWindowDelegate {
  let canvas = Canvas(), scroll = NSScrollView(), well = NSColorWell(),
    info = NSTextField(labelWithString: "")
  var buttons = [ActionButton]()
  var artwork: Artwork
  var past = [Artwork](), future = [Artwork]()
  var styles = [Tool: Style]()
  var paletteColor = Style().color
  var autoFit = true
  let sizeText = NSTextField(labelWithString: "")
  let context = NSStackView()
  let header = NSStackView()
  let footer = NSStackView()
  let zoomText = NSTextField(labelWithString: "")
  var undoButton = ActionButton()
  var redoButton = ActionButton()
  let cropButton = StudioButton(tr("Cắt ảnh"), "checkmark", width: 108, kind: .primary)
  let cropSize = NSTextField(labelWithString: "")

  init(_ image: NSImage) {
    artwork = Artwork(base: image)
    let screen = NSScreen.main?.visibleFrame.size ?? S(width: 1280, height: 800)
    let size = S(
      width: min(1320, max(960, screen.width * 0.87)),
      height: min(920, max(490, screen.height * 0.86)))
    super.init(
      contentRect: R(origin: .zero, size: size),
      styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false
    )
    title = "Chớp"
    titlebarAppearsTransparent = true
    backgroundColor = Studio.paper
    isReleasedWhenClosed = false
    minSize = S(width: 960, height: 480)
    canvas.editor = self
    canvas.photo = image
    canvas.setFrameSize(image.size)
    scroll.contentView = CenterClip()
    scroll.hasHorizontalScroller = true
    scroll.hasVerticalScroller = true
    scroll.autohidesScrollers = true
    scroll.drawsBackground = false
    scroll.documentView = canvas
    scroll.allowsMagnification = true
    scroll.minMagnification = 0.005
    scroll.maxMagnification = 32
    setupStudio()
    center()
    contentView?.layoutSubtreeIfNeeded()
    fit()
    choose(.arrow)
    delegate = self
  }
  func windowWillClose(_ notification: Notification) {
    well.deactivate()
    app.editors.removeAll { $0 === self }
  }
  func windowDidResize(_ notification: Notification) {
    if autoFit { fit() }
  }
  func windowDidChangeBackingProperties(_ notification: Notification) { updateZoom() }
  func note(_ s: String) {
    info.stringValue = s
    info.toolTip = s
  }
  func choose(_ t: Tool, pasted: NSImage? = nil) {
    canvas.finishText()
    if t == .overlay {
      guard let image = pasted ?? loadPhoto() else { return }
      canvas.overlay = image
    }
    canvas.clearInteraction()
    canvas.tool = t
    var style = styles[t] ?? Style()
    if t == .text && styles[t] == nil {
      style.fontSize = max(32, min(112, round(18 / scroll.magnification)))
    }
    if t == .highlight && styles[t] == nil { style.alpha = 0.35 }
    if ![Tool.cover, .highlight].contains(t) {
      style.color = paletteColor
    } else if styles[t] == nil {
      style.color = t == .cover ? .black : Studio.colors[2]
    }
    canvas.style = style
    refreshControls()
    invalidateCursorRects(for: canvas)
    makeFirstResponder(canvas)
  }
  func setColor(_ color: NSColor) {
    canvas.style.color = color.withAlphaComponent(1)
    if ![Tool.cover, .highlight].contains(canvas.currentTool) { paletteColor = canvas.style.color }
    styleChanged()
  }
  func styleChanged() {
    if let input = canvas.inlineText {
      input.refreshStyle()
      refreshControls()
      makeFirstResponder(input)
      return
    }
    if canvas.selected != nil {
      canvas.updateSelected { mark in
        let top = mark.bounds.maxY
        mark.style = canvas.style
        if mark.tool == .text {
          let frame = mark.bounds
          mark.points = [
            P(
              x: max(0, min(frame.minX, canvas.bounds.width - frame.width)),
              y: max(0, min(canvas.bounds.height, top) - frame.height))
          ]
        }
      }
    } else {
      styles[canvas.tool] = canvas.style
      refreshControls()
    }
    makeFirstResponder(canvas)
  }
  @objc func colorChanged() { setColor(well.color) }
  @objc func sizeChanged(_ sender: NSSlider) {
    canvas.style.width = sender.doubleValue.rounded()
    styleChanged()
  }
  @objc func alphaChanged(_ sender: NSSlider) {
    canvas.style.alpha = sender.doubleValue / 100
    styleChanged()
  }
  func fit() {
    let s = scroll.contentSize
    let b = canvas.bounds
    guard s.width > 40, s.height > 40 else { return }
    autoFit = true
    scroll.magnification = max(0.005, min(1, (s.width - 48) / b.width, (s.height - 48) / b.height))
    updateZoom()
  }
  func zoom(_ by: CGFloat) {
    autoFit = false
    scroll.magnification = max(0.005, min(32, scroll.magnification * by))
    updateZoom()
  }
  func updateZoom() {
    let percent = scroll.magnification * backingScaleFactor * 100
    zoomText.stringValue =
      percent < 1 ? String(format: "%.1f%%", percent) : "\(Int(percent.rounded()))%"
    canvas.needsDisplay = true
    scroll.superview?.needsDisplay = true
  }
  func apply(_ state: Artwork, selecting index: Int? = nil) {
    let changed = canvas.photo.size != state.base.size
    canvas.clearInteraction()
    artwork = state
    canvas.photo = state.composite()
    canvas.setFrameSize(state.base.size)
    if changed { fit() }
    if let index { canvas.select(index) } else { refreshControls() }
  }
  func commit(_ next: Artwork, selecting index: Int? = nil) {
    future = []
    past.append(artwork)
    // Account for each shared bitmap only once, including pasted overlays.
    var seen = Set<ObjectIdentifier>()
    var pixels: CGFloat = 0
    func count(_ image: NSImage) {
      if seen.insert(ObjectIdentifier(image)).inserted {
        pixels += image.size.width * image.size.height
      }
    }
    for i in past.indices.reversed() {
      count(past[i].base)
      for mark in past[i].marks { if let image = mark.image { count(image) } }
      if i < past.count - 1 && (pixels > 75_000_000 || past.count - i > 30) {
        past.removeFirst(i + 1)
        break
      }
    }
    apply(next, selecting: index)
  }
  func replace(_ image: NSImage?) {
    guard let image else {
      alert(tr("Ảnh vượt giới hạn 60 triệu điểm ảnh."))
      return
    }
    commit(Artwork(base: image, nextNumber: artwork.nextNumber))
  }
  func undoEdit(_ redo: Bool) {
    if let input = canvas.inlineText {
      if redo { input.undoManager?.redo() } else { input.undoManager?.undo() }
      return
    }
    if canvas.crop != nil {
      canvas.clearInteraction()
      refreshControls()
      return
    }
    if redo, let next = future.popLast() {
      past.append(artwork)
      apply(next)
    } else if !redo, let previous = past.popLast() {
      future.append(artwork)
      apply(previous)
    }
  }
  func transformPhoto(_ action: Int) {
    canvas.finishText()
    let img = canvas.photo!
    let s = img.size
    switch action {
    case 1:
      guard let str = ask(tr("Chiều rộng mới (px) · giữ tỉ lệ"), String(Int(s.width))),
        let w = Int(str), w > 0, w <= 60000
      else { return }
      let h = max(1, round(CGFloat(w) * s.height / s.width))
      guard CGFloat(w) * h <= 60_000_000 else {
        alert(tr("Ảnh quá lớn"))
        return
      }
      replace(render(S(width: CGFloat(w), height: h)) { img.draw(in: $0) })
    case 2, 3: replace(img.backdrop(action == 2 ? nil : well.color))
    case 4, 5:
      if let other = loadPhoto() {
        replace(img.join(other, vertical: action == 4))
      }
    case 6:
      replace(
        render(S(width: s.height, height: s.width)) { _ in
          let c = NSGraphicsContext.current!.cgContext
          c.translateBy(x: 0, y: s.width)
          c.rotate(by: -.pi / 2)
          img.draw(in: img.area)
        })
    case 7: save(.jpeg)
    case 8: save(.pdf)
    default: break
    }
  }
  var outputImage: NSImage {
    canvas.finishText()
    if let crop = canvas.crop { return canvas.photo.part(crop) }
    return canvas.photo
  }
  var imagePasteboard = NSPasteboard.general
  func copyPhoto() {
    let pb = imagePasteboard
    pb.clearContents()
    guard pb.writeObjects([outputImage]) else {
      note(tr("Không sao chép được ảnh. Hãy thử lại."))
      return
    }
    if ShortcutPanel.closeAfterCopy {
      close()
      return
    }
    note(tr("Đã sao chép ảnh"))
  }
  func save(_ type: UTType) {
    let p = NSSavePanel()
    p.allowedContentTypes = [type]
    p.nameFieldStringValue =
      "Chop-" + String(Int(Date().timeIntervalSince1970)) + "."
      + (type.preferredFilenameExtension ?? "png")
    guard p.runModal() == .OK, let url = p.url else { return }
    do {
      guard let data = exportData(type) else { throw CocoaError(.fileWriteUnknown) }
      try data.write(to: url, options: .atomic)
      note(tr("Đã lưu ") + url.lastPathComponent)
    } catch { alert(error.localizedDescription) }
  }
  func exportData(_ type: UTType) -> Data? {
    let image = outputImage
    if type == .pdf {
      let view = NSImageView(image: image)
      view.frame = image.area
      return view.dataWithPDF(inside: view.bounds)
    }
    return image.bitmap.representation(
      using: type == .png ? .png : .jpeg, properties: [.compressionFactor: 0.94])
  }
  func pin() {
    let img = outputImage
    let k = min(1, 500 / img.size.width, 500 / img.size.height)
    let p = NSPanel(
      contentRect: R(x: 0, y: 0, width: img.size.width * k, height: img.size.height * k),
      styleMask: [.titled, .closable, .resizable, .utilityWindow], backing: .buffered, defer: false)
    p.title = tr("Chớp · Ghim")
    p.isReleasedWhenClosed = false
    app.pins.append(p)
    p.delegate = app
    p.level = .floating
    p.hidesOnDeactivate = false
    p.isMovableByWindowBackground = true
    p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    let v = NSImageView(image: img)
    v.imageScaling = .scaleProportionallyUpOrDown
    p.contentView = v
    p.contentAspectRatio = img.size
    p.center()
    p.orderFrontRegardless()
  }
  override func performKeyEquivalent(with e: NSEvent) -> Bool {
    if e.modifierFlags.contains(.command) {
      if let input = firstResponder as? NSTextView {
        switch e.charactersIgnoringModifiers?.lowercased() {
        case "c": input.copy(nil)
        case "v": input.paste(nil)
        case "x": input.cut(nil)
        case "a": input.selectAll(nil)
        case "z":
          if e.modifierFlags.contains(.shift) {
            input.undoManager?.redo()
          } else {
            input.undoManager?.undo()
          }
        case "b" where canvas.inlineText === input:
          canvas.style.bold.toggle()
          styleChanged()
        default: break
        }
        if ["c", "v", "x", "a", "z", "b", "d"].contains(
          e.charactersIgnoringModifiers?.lowercased() ?? "")
        {
          return true
        }
      }
      switch e.charactersIgnoringModifiers?.lowercased() {
      case "d": canvas.duplicateSelected()
      case "c": copyPhoto()
      case ",": app.openShortcuts()
      case "s": save(.png)
      case "z": undoEdit(e.modifierFlags.contains(.shift))
      case "w": close()
      case "=", "+": zoom(1.25)
      case "-": zoom(0.8)
      case "0": fit()
      case "v":
        if let img = NSImage(pasteboard: .general)?.pixels() {
          choose(.overlay, pasted: img)
          note(tr("Kéo để chèn ảnh"))
          makeFirstResponder(canvas)
        }
      default: return super.performKeyEquivalent(with: e)
      }
      return true
    }
    return super.performKeyEquivalent(with: e)
  }
}

extension Controller: NSWindowDelegate {
  func windowWillClose(_ notification: Notification) {
    if let p = notification.object as? NSPanel { pins.removeAll { $0 === p } }
  }
}
