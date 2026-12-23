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
func copyText(_ text: String) {
  let pb = NSPasteboard.general
  pb.clearContents()
  pb.setString(text, forType: .string)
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
  let opacity = NSSlider(value: 1, minValue: 0.1, maxValue: 1, target: nil, action: nil)
  var buttons = [ActionButton]()
  typealias State = (NSImage, Int)
  var past = [State](), future = [State]()
  init(_ image: NSImage) {
    super.init(
      contentRect: R(x: 0, y: 0, width: 1040, height: 720),
      styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false
    )
    title = "Chớp"
    isReleasedWhenClosed = false
    delegate = self
    minSize = S(width: 880, height: 390)
    canvas.editor = self
    canvas.photo = image
    canvas.setFrameSize(image.size)
    scroll.contentView = CenterClip()
    scroll.hasHorizontalScroller = true
    scroll.hasVerticalScroller = true
    scroll.autohidesScrollers = true
    scroll.backgroundColor = NSColor(calibratedWhite: 0.14, alpha: 1)
    scroll.documentView = canvas
    scroll.allowsMagnification = true
    scroll.minMagnification = 0.005
    scroll.maxMagnification = 32
    for t in Tool.allCases {
      let b = ActionButton("", t.symbol) { [weak self] in self?.choose(t) }
      b.toolTip = t.name + "  ·  " + t.key.uppercased()
      b.setButtonType(.pushOnPushOff)
      b.bezelStyle = .regularSquare
      b.isBordered = false
      if b.image == nil {
        b.title = t.key.uppercased()
        b.imagePosition = .noImage
      }
      width(b, 32)
      b.heightAnchor.constraint(equalToConstant: 30).isActive = true
      buttons.append(b)
    }
    well.color = canvas.ink
    well.target = self
    well.action = #selector(colorChanged)
    width(well, 42)
    let slider = NSSlider(
      value: 5, minValue: 1, maxValue: 24, target: self, action: #selector(sizeChanged(_:)))
    width(slider, 84)
    slider.toolTip = tr("Độ dày nét và cỡ chữ")
    width(opacity, 68)
    opacity.toolTip = tr("Độ đậm ảnh chèn")
    let bar = row(buttons + [well, slider, opacity], gap: 5)
    let more = NSPopUpButton(frame: .zero, pullsDown: true)
    more.addItems(withTitles: [
      tr("Biến đổi"), tr("Đổi kích thước…"), tr("Nền chuyển màu"), tr("Nền theo màu bút"), tr("Ghép dọc…"),
      tr("Ghép ngang…"), tr("Xoay 90°"), tr("Xuất JPEG…"), tr("Xuất PDF…"),
    ])
    more.target = self
    more.action = #selector(transformPhoto(_:))
    let actions = row([
      ActionButton("", "arrow.uturn.backward") { [weak self] in self?.undoEdit(false) },
      ActionButton("", "arrow.uturn.forward") { [weak self] in self?.undoEdit(true) }, more,
      ActionButton(tr("Chữ / QR"), "text.viewfinder") { [weak self] in
        if let self { app.read(self.canvas.photo) }
      }, ActionButton(tr("Ghim"), "pin") { [weak self] in self?.pin() },
      ActionButton(tr("Sao chép"), "doc.on.doc") { [weak self] in self?.copyPhoto() },
      ActionButton(tr("Lưu PNG"), "square.and.arrow.down") { [weak self] in self?.save(.png) },
    ])
    info.font = .monospacedSystemFont(ofSize: 12, weight: .medium)
    info.textColor = .secondaryLabelColor
    let foot = row([
      info, ActionButton("−") { [weak self] in self?.zoom(0.8) },
      ActionButton(tr("Vừa khung")) { [weak self] in self?.fit() },
      ActionButton("+") { [weak self] in self?.zoom(1.25) },
      ActionButton("1:1") { [weak self] in
        self?.scroll.magnification = 1 / (self?.backingScaleFactor ?? 2)
      },
    ])
    let v = contentView!
    for sub in [bar, actions, scroll, foot] {
      sub.translatesAutoresizingMaskIntoConstraints = false
      v.addSubview(sub)
      sub.centerXAnchor.constraint(equalTo: v.centerXAnchor).isActive = true
    }
    NSLayoutConstraint.activate([
      bar.topAnchor.constraint(equalTo: v.topAnchor, constant: 9),
      actions.topAnchor.constraint(equalTo: bar.bottomAnchor, constant: 7),
      scroll.topAnchor.constraint(equalTo: actions.bottomAnchor, constant: 10),
      scroll.widthAnchor.constraint(equalTo: v.widthAnchor),
      foot.topAnchor.constraint(equalTo: scroll.bottomAnchor, constant: 7),
      foot.bottomAnchor.constraint(equalTo: v.bottomAnchor, constant: -7),
    ])
    center()
    v.layoutSubtreeIfNeeded()
    fit()
    choose(.arrow)
  }
  func windowWillClose(_ notification: Notification) { app.editors.removeAll { $0 === self } }
  func note(_ s: String) { info.stringValue = s }
  func choose(_ t: Tool, pasted: NSImage? = nil) {
    if t == .overlay {
      guard let img = pasted ?? loadPhoto() else {
        buttons[t.rawValue].state = .off
        return
      }
      canvas.overlay = img
    }
    canvas.points = []
    canvas.tool = t
    for (i, b) in buttons.enumerated() {
      b.state = i == t.rawValue ? .on : .off
      b.contentTintColor = i == t.rawValue ? .controlAccentColor : .labelColor
    }
    note("\(Int(canvas.photo.size.width)) × \(Int(canvas.photo.size.height)) px   ·   " + t.name)
    makeFirstResponder(canvas)
  }
  @objc func colorChanged() { canvas.ink = well.color }
  @objc func sizeChanged(_ s: NSSlider) { canvas.weight = s.doubleValue }
  func fit() {
    let s = scroll.contentSize
    let b = canvas.bounds
    scroll.magnification = max(0.005, min(1, (s.width - 32) / b.width, (s.height - 32) / b.height))
  }
  func zoom(_ by: CGFloat) { scroll.magnification = max(0.005, min(32, scroll.magnification * by)) }
  func apply(_ state: State) {
    let changed = canvas.photo.size != state.0.size
    canvas.photo = state.0
    canvas.number = state.1
    canvas.setFrameSize(state.0.size)
    canvas.needsDisplay = true
    if changed { fit() }
    note("\(Int(state.0.size.width)) × \(Int(state.0.size.height)) px   ·   " + canvas.tool.name)
  }
  func replace(_ image: NSImage?, increment: Bool = false) {
    guard let image else {
      alert(tr("Ảnh vượt giới hạn 60 triệu điểm ảnh."))
      return
    }
    future = []
    past.append((canvas.photo, canvas.number))
    while past.count > 1
      && (past.count > 30
        || past.reduce(0, { $0 + $1.0.size.width * $1.0.size.height }) > 75_000_000)
    { past.removeFirst() }
    apply((image, canvas.number + (increment ? 1 : 0)))
  }
  func undoEdit(_ redo: Bool) {
    let current: State = (canvas.photo, canvas.number)
    if redo, let next = future.popLast() {
      past.append(current)
      apply(next)
    } else if !redo, let prev = past.popLast() {
      future.append(current)
      apply(prev)
    }
  }
  @objc func transformPhoto(_ menu: NSPopUpButton) {
    let img = canvas.photo!
    let s = img.size
    switch menu.indexOfSelectedItem {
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
    case 2, 3: replace(img.backdrop(menu.indexOfSelectedItem == 2 ? nil : well.color))
    case 4, 5:
      if let other = loadPhoto() {
        replace(img.join(other, vertical: menu.indexOfSelectedItem == 4))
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
  var imagePasteboard = NSPasteboard.general
  func copyPhoto() {
    let pb = imagePasteboard
    pb.clearContents()
    guard pb.writeObjects([canvas.photo!]) else {
      note(tr("Không sao chép được ảnh. Hãy thử lại."))
      return
    }
    if ShortcutPanel.closeAfterCopy { close(); return }
    note(tr("Đã sao chép ảnh"))
  }
  func save(_ type: UTType) {
    let p = NSSavePanel()
    p.allowedContentTypes = [type]
    p.nameFieldStringValue =
      "Chop-" + String(Int(Date().timeIntervalSince1970)) + "."
      + (type.preferredFilenameExtension ?? "png")
    guard p.runModal() == .OK, let url = p.url else { return }
    let data: Data?
    if type == .pdf {
      let v = NSImageView(image: canvas.photo)
      v.frame = canvas.bounds
      data = v.dataWithPDF(inside: v.bounds)
    } else {
      data = canvas.photo.bitmap.representation(
        using: type == .png ? .png : .jpeg, properties: [.compressionFactor: 0.94])
    }
    do {
      guard let data else { throw CocoaError(.fileWriteUnknown) }
      try data.write(to: url, options: .atomic)
      note(tr("Đã lưu ") + url.lastPathComponent)
    } catch { alert(error.localizedDescription) }
  }
  func pin() {
    let img = canvas.photo!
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
      switch e.charactersIgnoringModifiers?.lowercased() {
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
