import Cocoa

enum Studio {
  static func rgb(_ hex: Int) -> NSColor {
    NSColor(
      srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat((hex >> 8) & 255) / 255,
      blue: CGFloat(hex & 255) / 255, alpha: 1)
  }
  static func adaptive(_ light: Int, _ dark: Int) -> NSColor {
    NSColor(name: nil) { appearance in
      rgb(appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light)
    }
  }
  static let paper = adaptive(0xffffff, 0x24282d)
  static let tint = adaptive(0xf6f8fa, 0x21252a)
  static let accent = adaptive(0x007c78, 0x5cdbca)
  static let ink = adaptive(0x253345, 0xeaf1f6)
  static let secondary = adaptive(0x566578, 0xb8c3ce)
  static let stroke = adaptive(0xdde3e9, 0x40464f)
  static let colors = [
    Style().color, rgb(0xff802c), rgb(0xffcd24), rgb(0x1cb477), rgb(0x1978f2), rgb(0x8058e9),
    rgb(0x19212d), NSColor.white,
  ]
}

// Render SF Symbols in the editor's active, inactive and hover states.
class StudioButton: ActionButton {
  enum Kind { case plain, primary, subtle, swatch }
  var kind = Kind.plain
  var accent: NSColor?
  var active = false { didSet { needsDisplay = true } }
  var hovered = false { didSet { needsDisplay = true } }
  var glyph = ""
  var hasMenu = false
  var onMenu: ((StudioButton) -> Void)?
  convenience init(
    _ text: String, _ symbol: String = "", width w: CGFloat = 32,
    kind: Kind = .plain, tip: String = "", _ block: @escaping () -> Void = {}
  ) {
    self.init(frame: .zero)
    title = text
    glyph = symbol
    self.kind = kind
    isBordered = false
    focusRingType = .none
    setButtonType(.momentaryChange)
    setAccessibilityLabel(tip.isEmpty ? text : tip)
    toolTip = tip.isEmpty ? nil : tip
    target = self
    action = #selector(fire)
    run = block
    width(self, w)
    heightAnchor.constraint(equalToConstant: kind == .swatch ? 26 : 32).isActive = true
  }
  override func fire() {
    if let onMenu { onMenu(self) } else { run() }
  }
  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    for area in trackingAreas { removeTrackingArea(area) }
    addTrackingArea(
      NSTrackingArea(
        rect: .zero, options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
        owner: self))
  }
  override func mouseEntered(with e: NSEvent) { hovered = true }
  override func mouseExited(with e: NSEvent) { hovered = false }
  override func draw(_ dirtyRect: R) {
    let rect = bounds
    if let accent {
      let d: CGFloat = hovered ? 2 : 3.5
      let circle = NSBezierPath(ovalIn: rect.insetBy(dx: d, dy: d))
      accent.setFill()
      circle.fill()
      NSColor.black.withAlphaComponent(0.15).setStroke()
      circle.lineWidth = 0.7
      circle.stroke()
      if active {
        Studio.accent.setStroke()
        let outline = NSBezierPath(ovalIn: rect.insetBy(dx: 0.8, dy: 0.8))
        outline.lineWidth = 1.6
        outline.stroke()
      }
      return
    }
    let primary = kind == .primary
    let hover = isEnabled && (hovered || isHighlighted)
    let path = NSBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), xRadius: 8, yRadius: 8)
    if primary || active || hover || kind == .subtle {
      let fill =
        primary
        ? Studio.rgb(hover ? 0x006b68 : 0x007e78)
        : active
          ? Studio.accent.withAlphaComponent(hover ? 0.2 : 0.13)
          : Studio.ink.withAlphaComponent(hover ? 0.10 : 0.055)
      fill.setFill()
      path.fill()
    }
    let fg =
      !isEnabled
      ? NSColor.disabledControlTextColor : primary ? .white : active ? Studio.accent : Studio.ink
    let attrs: [NSAttributedString.Key: Any] = [
      .foregroundColor: fg, .font: NSFont.systemFont(ofSize: 13, weight: .semibold),
    ]
    let size = (title as NSString).size(withAttributes: attrs)
    let iconSize: CGFloat = title.isEmpty ? 16 : 13
    func symbol(_ name: String, _ size: CGFloat) -> NSImage? {
      guard !name.isEmpty else { return nil }
      let config = NSImage.SymbolConfiguration(pointSize: size, weight: .medium)
        .applying(.init(paletteColors: [fg]))
      return NSImage(systemSymbolName: name, accessibilityDescription: nil)?
        .withSymbolConfiguration(config)
    }
    let icon = symbol(glyph, iconSize)
    let arrow = hasMenu ? symbol("chevron.down", 9) : nil
    let iconWidth = (icon?.size.width ?? 0) + (title.isEmpty || icon == nil ? 0 : 6)
    var x = (rect.width - size.width - iconWidth - (arrow == nil ? 0 : 17)) / 2
    func drawSymbol(_ image: NSImage) {
      image.draw(
        in: R(origin: P(x: x, y: rect.midY - image.size.height / 2), size: image.size),
        from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    }
    if let icon { drawSymbol(icon) }
    x += iconWidth
    (title as NSString).draw(at: P(x: x, y: rect.midY - size.height / 2), withAttributes: attrs)
    if let arrow {
      x += size.width + 6
      drawSymbol(arrow)
    }
  }
}

final class WorkSurface: NSView {
  weak var scroll: NSScrollView?
  override func draw(_ dirtyRect: R) {
    let dot = Studio.adaptive(0xc9d1db, 0x303741)
    Studio.adaptive(0xe9edf2, 0x171b21).setFill()
    bounds.fill()
    dot.setFill()
    let dots = NSBezierPath()
    for y in stride(from: CGFloat(8), to: bounds.height, by: 16) {
      for x in stride(from: CGFloat(8), to: bounds.width, by: 16) {
        dots.appendOval(in: R(x: x, y: y, width: 1.4, height: 1.4))
      }
    }
    dots.fill()
    guard let doc = scroll?.documentView else { return }
    let frame = convert(doc.bounds, from: doc)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowBlurRadius = 14
    shadow.shadowOffset = S(width: 0, height: -4)
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.20)
    shadow.set()
    Studio.paper.setFill()
    frame.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSColor.black.withAlphaComponent(0.12).setStroke()
    NSBezierPath(rect: frame.insetBy(dx: -0.5, dy: -0.5)).stroke()
  }
}

extension Editor {
  private func divider() -> NSView {
    let v = NSView()
    v.wantsLayer = true
    v.layer?.backgroundColor = Studio.stroke.cgColor
    width(v, 1)
    v.heightAnchor.constraint(equalToConstant: 20).isActive = true
    return v
  }
  private func tag(_ text: String, strong: Bool = false, mono: Bool = false) -> NSTextField {
    let f = NSTextField(labelWithString: text)
    f.font =
      mono
      ? .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
      : .systemFont(ofSize: 13, weight: strong ? .semibold : .medium)
    f.textColor = strong ? Studio.ink : Studio.secondary
    return f
  }
  private func bar(_ stack: NSStackView, _ items: [NSView], gap: CGFloat) {
    for v in stack.arrangedSubviews {
      stack.removeArrangedSubview(v)
      v.removeFromSuperview()
    }
    stack.spacing = gap
    stack.alignment = .centerY
    stack.distribution = .fill
    stack.detachesHiddenViews = false
    for item in items { stack.addArrangedSubview(item) }
  }
  private func spacer() -> NSView {
    let v = NSView()
    v.setContentHuggingPriority(.init(1), for: .horizontal)
    v.widthAnchor.constraint(greaterThanOrEqualToConstant: 0).isActive = true
    return v
  }
  func setupStudio() {
    let v = contentView!
    let strip = NSBox()
    strip.boxType = .custom
    strip.fillColor = Studio.tint
    strip.borderWidth = 0
    let surface = WorkSurface()
    surface.scroll = scroll
    surface.addSubview(scroll)
    let topBorder = NSBox()
    topBorder.boxType = .separator
    for sub in [header, strip, context, surface, footer, topBorder] {
      sub.translatesAutoresizingMaskIntoConstraints = false
      v.addSubview(sub)
      let pad: CGFloat = [header, context, footer].contains(where: { $0 === sub }) ? 16 : 0
      sub.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: pad).isActive = true
      sub.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -pad).isActive = true
    }
    scroll.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
      header.topAnchor.constraint(equalTo: v.topAnchor),
      header.heightAnchor.constraint(equalToConstant: 48),
      topBorder.topAnchor.constraint(equalTo: header.bottomAnchor),
      strip.topAnchor.constraint(equalTo: topBorder.bottomAnchor),
      strip.heightAnchor.constraint(equalToConstant: 46),
      context.topAnchor.constraint(equalTo: strip.topAnchor),
      context.bottomAnchor.constraint(equalTo: strip.bottomAnchor),
      surface.topAnchor.constraint(equalTo: strip.bottomAnchor),
      surface.bottomAnchor.constraint(equalTo: footer.topAnchor),
      footer.heightAnchor.constraint(equalToConstant: 44),
      footer.bottomAnchor.constraint(equalTo: v.bottomAnchor),
      scroll.leadingAnchor.constraint(equalTo: surface.leadingAnchor),
      scroll.trailingAnchor.constraint(equalTo: surface.trailingAnchor),
      scroll.topAnchor.constraint(equalTo: surface.topAnchor),
      scroll.bottomAnchor.constraint(equalTo: surface.bottomAnchor),
    ])
    well.target = self
    well.action = #selector(colorChanged)
    well.colorWellStyle = .minimal
    width(well, 26)
    well.heightAnchor.constraint(equalToConstant: 24).isActive = true
    cropButton.run = { [weak self] in self?.canvas.acceptCrop() }
    scroll.contentView.postsBoundsChangedNotifications = true
    NotificationCenter.default.addObserver(
      self, selector: #selector(viewportChanged), name: NSView.boundsDidChangeNotification,
      object: scroll.contentView)
    NotificationCenter.default.addObserver(
      self, selector: #selector(userZoom), name: NSScrollView.willStartLiveMagnifyNotification,
      object: scroll)
    reloadStudio()
  }
  @objc private func viewportChanged() { updateZoom() }
  @objc private func userZoom() { autoFit = false }

  func reloadStudio() {
    buttons = Tool.allCases.map { t in
      let b = StudioButton("", t.symbol, width: 33, tip: t.name + "  ·  " + t.key.uppercased()) {
        [weak self] in self?.choose(t)
      }
      if NSImage(systemSymbolName: t.symbol, accessibilityDescription: nil) == nil {
        b.title = t.key.uppercased()
      }
      return b
    }
    let groups: [[Tool]] = [
      [.select, .crop], [.arrow, .line, .pen, .rect, .oval], [.text, .number, .highlight],
      [.blur, .pixel, .cover, .erase], [.ruler, .pick, .overlay],
    ]
    var tools = [NSView]()
    for group in groups {
      if !tools.isEmpty { tools.append(divider()) }
      tools.append(row(group.map { buttons[$0.rawValue] }, gap: 1))
    }
    undoButton = StudioButton("", "arrow.uturn.backward", tip: tr("Hoàn tác") + "   ⌘Z") {
      [weak self] in self?.undoEdit(false)
    }
    redoButton = StudioButton("", "arrow.uturn.forward", tip: tr("Làm lại") + "   ⇧⌘Z") {
      [weak self] in self?.undoEdit(true)
    }
    let copy = StudioButton(
      tr("Sao chép"), "doc.on.doc", width: 108, kind: .primary, tip: tr("Sao chép") + "   ⌘C"
    ) { [weak self] in self?.copyPhoto() }
    let export = StudioButton(tr("Xuất"), "square.and.arrow.up", width: 100, kind: .subtle)
    export.hasMenu = true
    export.onMenu = { [weak self] button in self?.menu(button, export: true) }
    bar(
      header,
      [
        row([undoButton, redoButton], gap: 0), divider(), row(tools, gap: 5), spacer(), copy,
        export,
      ], gap: 8)
    let more = StudioButton(tr("Biến đổi"), "slider.horizontal.3", width: 120)
    more.hasMenu = true
    more.onMenu = { [weak self] button in self?.menu(button, export: false) }
    let pin = StudioButton(tr("Ghim"), "pin", width: 74) { [weak self] in self?.pin() }
    let ocr = StudioButton(tr("Chữ / QR"), "text.viewfinder", width: 100) { [weak self] in
      if let self { app.read(self.outputImage) }
    }
    let zoomOut = StudioButton("", "minus", tip: tr("Thu nhỏ") + "   ⌘−") { [weak self] in
      self?.zoom(0.8)
    }
    let zoomIn = StudioButton("", "plus", tip: tr("Phóng to") + "   ⌘+") { [weak self] in
      self?.zoom(1.25)
    }
    let fit = StudioButton("", "arrow.up.left.and.arrow.down.right", tip: tr("Vừa khung") + "   ⌘0")
    { [weak self] in self?.fit() }
    let actual = StudioButton("1:1", width: 36, tip: tr("Điểm ảnh thật")) { [weak self] in
      guard let self else { return }
      self.zoom(1 / (self.backingScaleFactor * self.scroll.magnification))
    }
    for label in [sizeText, info, zoomText, cropSize] {
      label.textColor = Studio.secondary
      label.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
    }
    zoomText.alignment = .center
    info.lineBreakMode = .byTruncatingTail
    info.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    info.setContentHuggingPriority(.defaultLow, for: .horizontal)
    if zoomText.constraints.isEmpty { width(zoomText, 52) }
    bar(
      footer,
      [
        sizeText, divider(), info, row([more, ocr, pin], gap: 0), divider(),
        row([zoomOut, zoomText, zoomIn, fit, actual], gap: 1),
      ], gap: 12)
    refreshControls()
  }
  private func menu(_ button: StudioButton, export: Bool) {
    let menu = NSMenu()
    let labels =
      export
      ? [tr("Lưu PNG"), tr("Xuất JPEG…"), tr("Xuất PDF…")]
      : [
        tr("Đổi kích thước…"), tr("Nền chuyển màu"), tr("Nền theo màu bút"), tr("Ghép dọc…"),
        tr("Ghép ngang…"), tr("Xoay 90°"),
      ]
    let symbols =
      export
      ? ["photo", "photo", "doc.richtext"]
      : [
        "arrow.up.left.and.arrow.down.right", "circle.lefthalf.filled", "paintpalette",
        "rectangle.split.1x2", "rectangle.split.2x1", "rotate.right",
      ]
    for (i, name) in labels.enumerated() {
      let item = menu.addItem(
        withTitle: name, action: #selector(chosenMenuItem(_:)),
        keyEquivalent: export && i == 0 ? "s" : "")
      item.tag = export ? [0, 7, 8][i] : i + 1
      item.target = self
      item.image = NSImage(systemSymbolName: symbols[i], accessibilityDescription: nil)
    }
    menu.popUp(positioning: nil, at: P(x: 0, y: button.bounds.height + 3), in: button)
  }
  @objc private func chosenMenuItem(_ item: NSMenuItem) {
    if item.tag == 0 { save(.png) } else { transformPhoto(item.tag) }
  }
  func cropChanged() {
    cropButton.isEnabled = canvas.crop != nil
    undoButton.isEnabled = canvas.crop != nil || !past.isEmpty
    if let rect = canvas.crop {
      cropSize.stringValue = "\(Int(rect.width)) × \(Int(rect.height)) px"
    } else {
      cropSize.stringValue = tr("Kéo để chọn vùng")
    }
    canvas.needsDisplay = true
  }
  func refreshControls() {
    let tool = canvas.currentTool
    for (i, b) in buttons.enumerated() {
      let active = i == canvas.tool.rawValue
      (b as? StudioButton)?.active = active
      b.state = active ? .on : .off
    }
    undoButton.isEnabled = !past.isEmpty
    redoButton.isEnabled = !future.isEmpty
    let size = canvas.photo.size
    sizeText.stringValue = "\(Int(size.width)) × \(Int(size.height)) px"
    let style = canvas.style
    let selected = canvas.selected != nil
    var items: [NSView] = [tag(tool.name, strong: true), divider()]
    let colors = ![Tool.pick, .crop, .select, .blur, .pixel, .erase, .overlay].contains(tool)
    if colors {
      well.color = style.color
      well.toolTip = tr("Màu tuỳ chỉnh")
      var swatches: [NSView] = Studio.colors.map { color in
        let button = StudioButton(
          "", width: 26, kind: .swatch, tip: color.usingColorSpace(.sRGB)?.hex ?? ""
        ) { [weak self] in self?.setColor(color) }
        button.accent = color
        button.active = style.color.usingColorSpace(.sRGB)?.hex == color.usingColorSpace(.sRGB)?.hex
        return button
      }
      swatches.append(well)
      items += [row(swatches, gap: 3), divider()]
    }
    if tool == .text {
      let font = NSPopUpButton(frame: .zero, pullsDown: false)
      font.addItems(withTitles: [tr("Hệ thống"), tr("Bo tròn"), "Serif", "Mono"])
      font.selectItem(at: style.face)
      font.target = self
      font.action = #selector(changeTypeface(_:))
      font.toolTip = tr("Kiểu chữ")
      width(font, 112)
      let field = NSTextField(string: String(Int(style.fontSize)))
      field.alignment = .center
      field.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium)
      field.target = self
      field.action = #selector(changeFontSize(_:))
      field.toolTip = tr("Cỡ chữ") + " (8–256 px)"
      field.setAccessibilityLabel(tr("Cỡ chữ"))
      width(field, 48)
      let smaller = StudioButton("", "minus", width: 26, tip: tr("Giảm cỡ chữ")) { [weak self] in
        self?.setFontSize(style.fontSize - 1)
      }
      let larger = StudioButton("", "plus", width: 26, tip: tr("Tăng cỡ chữ")) { [weak self] in
        self?.setFontSize(style.fontSize + 1)
      }
      let bold = StudioButton("", "bold", tip: tr("In đậm")) { [weak self] in
        self?.canvas.style.bold.toggle()
        self?.styleChanged()
      }
      bold.active = style.bold
      items += [font, tag(tr("Cỡ chữ")), row([smaller, field, larger], gap: 1), bold]
    } else if [
      .arrow, .rect, .oval, .line, .pen, .ruler, .number, .blur, .pixel, .highlight,
      .overlay,
    ].contains(tool) {
      let alpha = tool == .overlay || tool == .highlight
      let name: String
      switch tool {
      case .highlight, .overlay: name = tr("Độ đậm")
      case .blur, .pixel: name = tr("Cường độ")
      case .number: name = tr("Cỡ số")
      default: name = tr("Nét")
      }
      let slider = NSSlider(
        value: alpha ? style.alpha * 100 : style.width, minValue: alpha ? 5 : 1,
        maxValue: alpha ? 100 : 24,
        target: self, action: alpha ? #selector(alphaChanged(_:)) : #selector(sizeChanged(_:)))
      slider.isContinuous = false
      slider.trackFillColor = Studio.accent
      slider.toolTip = name
      slider.setAccessibilityLabel(name)
      width(slider, 90)
      let value = tool == .number ? max(28, style.width * 8) : style.width
      let readout =
        alpha
        ? "\(Int((style.alpha*100).rounded()))%"
        : [.blur, .pixel].contains(tool) ? "\(Int(value))" : "\(Int(value)) px"
      items += [tag(name), slider, tag(readout, mono: true)]
    }
    if tool == .arrow || tool == .rect || tool == .oval {
      let icons =
        tool == .arrow
        ? ["arrowtriangle.right.fill", "arrow.right", "arrow.left.and.right"]
        : [tool.symbol, tool.symbol + ".fill"]
      let hints = tool == .arrow ? ["Đầu đặc", "Đầu mở", "Hai đầu"] : ["Viền", "Tô kín"]
      let controls = icons.enumerated().map { index, icon -> NSView in
        let b = StudioButton("", icon, tip: tr(hints[index])) { [weak self] in
          if tool == .arrow {
            self?.canvas.style.arrow = index
          } else {
            self?.canvas.style.solid = index == 1
          }
          self?.styleChanged()
        }
        b.active = index == (tool == .arrow ? style.arrow : (style.solid ? 1 : 0))
        return b
      }
      items += [divider(), row(controls, gap: 2)]
    }
    switch tool {
    case .select: items.append(tag(tr("Bấm vào chú thích để sửa hoặc kéo để di chuyển.")))
    case .crop:
      cropButton.title = tr("Cắt ảnh")
      cropButton.toolTip = tr("Cắt ảnh") + "   ↩"
      cropChanged()
      items += [
        cropSize, spacer(),
        StudioButton(tr("Huỷ"), "xmark", width: 90) { [weak self] in self?.choose(.select) },
        cropButton,
      ]
    case .pick: items.append(tag(tr("Bấm vào một điểm để chép mã màu HEX.")))
    case .erase: items.append(tag(tr("Kéo trên nền đồng màu để xoá bằng màu ở cạnh trái.")))
    case .cover: items.append(tag(tr("Kéo để che kín nội dung.")))
    default: break
    }
    if tool != .crop { items.append(spacer()) }
    if canvas.inlineText != nil {
      items += [
        StudioButton("", "xmark", tip: tr("Huỷ") + "  Esc") { [weak self] in
          self?.canvas.finishText(cancel: true)
        },
        StudioButton(tr("Xong"), "checkmark", width: 88, kind: .primary) { [weak self] in
          self?.canvas.finishText()
        },
      ]
    } else if selected {
      if tool == .text {
        items.append(
          StudioButton("", "square.and.pencil", tip: tr("Sửa chữ")) { [weak self] in
            self?.canvas.editText()
          })
      }
      items.append(
        StudioButton("", "plus.square.on.square", tip: tr("Nhân đôi") + "   ⌘D") { [weak self] in
          self?.canvas.duplicateSelected()
        })
      items.append(
        StudioButton("", "trash", tip: tr("Xoá") + "   ⌫") { [weak self] in
          self?.canvas.deleteSelected()
        })
    } else if tool != .crop {
      items.append(tag(tr("Phím") + "   " + tool.key.uppercased(), mono: true))
    }
    bar(context, items, gap: 12)
    if canvas.inlineText != nil {
      note(tr("Enter để xong · Shift + Enter xuống dòng · Esc để huỷ"))
      return
    }
    let hint: String
    switch tool {
    case .crop: hint = tr("Chỉnh bốn góc, nhấn Enter để cắt")
    case .arrow, .line, .ruler: hint = tr("Giữ Shift để vẽ ngang hoặc dọc")
    case .rect, .oval, .overlay: hint = tr("Giữ Shift để khoá tỉ lệ")
    case .select: hint = tr("Chọn") + "  ·  V"
    case .text, .number: hint = tr("Bấm trên ảnh để đặt chú thích")
    default: hint = tr("Giữ phím cách và kéo để di chuyển ảnh")
    }
    note(selected ? tr("Kéo hoặc dùng phím mũi tên để di chuyển") : hint)
  }
  @objc private func changeTypeface(_ sender: NSPopUpButton) {
    canvas.style.face = sender.indexOfSelectedItem
    styleChanged()
  }
  @objc func changeFontSize(_ sender: NSTextField) {
    guard let size = Int(sender.stringValue) else {
      sender.stringValue = String(Int(canvas.style.fontSize))
      return
    }
    setFontSize(CGFloat(size))
  }
  func setFontSize(_ value: CGFloat) {
    canvas.style.fontSize = min(256, max(8, value.rounded()))
    styleChanged()
  }
}
