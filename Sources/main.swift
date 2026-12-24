import Carbon
import Cocoa

var modes: [String] { [
  tr("Chụp vùng"), tr("Toàn màn hình"), tr("Chụp cửa sổ"), tr("Đọc chữ / QR"), tr("Chụp cuộn"), tr("Hẹn giờ 5 giây"),
  tr("Chụp lại vùng trước"), tr("Mở ảnh…"), tr("Ảnh từ bộ nhớ tạm"), tr("Bảng điều khiển"), tr("Thoát Chớp"),
] }
let symbols = [
  "viewfinder", "display", "macwindow", "text.viewfinder", "scroll", "timer", "repeat", "folder",
  "doc.on.clipboard", "square.grid.2x2", "power",
]
struct CaptureShortcut: Codable, Equatable {
  let code: Int
  let modifiers: Int
  let label: String
}
let captureShortcuts = [
  0: CaptureShortcut(code: kVK_ANSI_2, modifiers: shiftKey | cmdKey, label: "⇧⌘2"),
  1: CaptureShortcut(code: kVK_ANSI_1, modifiers: shiftKey | cmdKey, label: "⇧⌘1"),
  3: CaptureShortcut(code: kVK_ANSI_O, modifiers: controlKey | optionKey | cmdKey, label: "⌃⌥⌘O"),
]
class PickerWindow: NSWindow { override var canBecomeKey: Bool { true } }
class Picker: NSView {
  var start = P.zero, r = R.zero
  override var acceptsFirstResponder: Bool { true }
  override func resetCursorRects() { addCursorRect(bounds, cursor: .crosshair) }
  override func draw(_ dirtyRect: R) {
    NSColor.black.withAlphaComponent(0.35).setFill()
    bounds.fill()
    if r.width > 0 {
      NSColor.white.withAlphaComponent(0.01).setFill()
      r.fill(using: .copy)
      NSColor.white.setStroke()
      NSBezierPath(rect: r).stroke()
    }
    let msg =
      r.width > 0
      ? "\(Int(r.width)) × \(Int(r.height)) pt"
      : (app.mode == 4
        ? (app.automatic ? tr("Tự cuộn xuống   ·   Dừng từ menu Chớp") : tr("Cuộn chậm xuống   ·   Dừng từ menu Chớp"))
        : tr("Kéo chọn vùng chụp   ·   Esc để huỷ"))
    let pt =
      r.width > 0 ? P(x: r.minX, y: r.maxY + 5) : P(x: bounds.midX - 175, y: bounds.maxY - 100)
    (msg as NSString).draw(
      at: pt,
      withAttributes: [
        .foregroundColor: NSColor.white, .backgroundColor: NSColor.black,
        .font: NSFont.systemFont(ofSize: 16, weight: .medium),
      ])
  }
  override func mouseDown(with event: NSEvent) { start = event.locationInWindow }
  override func mouseDragged(with event: NSEvent) {
    r = box(start, event.locationInWindow).intersection(bounds).integral
    needsDisplay = true
  }
  override func mouseUp(with event: NSEvent) {
    mouseDragged(with: event)
    let f = window!.convertToScreen(r)
    app.selected(
      R(x: f.minX, y: NSScreen.screens[0].frame.maxY - f.maxY, width: f.width, height: f.height))
  }
  override func keyDown(with event: NSEvent) { if event.keyCode == 53 { app.cancel() } }
  override func rightMouseDown(with event: NSEvent) { app.cancel() }
}
class Controller: NSObject, NSApplicationDelegate, NSMenuDelegate {
  var status: NSStatusItem!, home: NSWindow!, editors = [Editor](), pickers = [NSWindow]()
  var mode = -1, last: R?, timer: Timer?, previous: NSImage?, combined: NSImage?, frames = 0,
    attempts = 0
  var pins = [NSPanel]()
  private var ocrSource: NSRunningApplication?
  private var ocrRequest = 0
  var bindings = ShortcutPanel.load(from: .standard)
  var homeButtons = [ActionButton]()
  var aboutWindow: AboutWindow?
  lazy var preferences = ShortcutPanel()
  var hotkeys = [EventHotKeyRef](), failed = Set<Int>()
  func applicationDidFinishLaunching(_ notification: Notification) {
    let atLogin = NSAppleEventManager.shared().currentAppleEvent?
      .paramDescriptor(forKeyword: AEKeyword(keyAELaunchedAsLogInItem)) != nil
    status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    status.button?.image =
      NSImage(systemSymbolName: "bolt.viewfinder", accessibilityDescription: "Chớp")
      ?? NSImage(systemSymbolName: "viewfinder", accessibilityDescription: "Chớp")
    var type = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, event, _ in
        var id = EventHotKeyID()
        GetEventParameter(
          event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
          MemoryLayout<EventHotKeyID>.size, nil, &id)
        app.go(Int(id.id))
        return noErr
      }, 1, &type, nil, nil)
    status.menu = makeStatusMenu()
    registerBindings()
    let main = NSMenu()
    let edit = NSMenu(title: tr("Sửa"))
    let root = NSMenuItem()
    main.addItem(root)
    root.submenu = edit
    for (t, k, a) in [
      (tr("Cắt"), "x", "cut:"), (tr("Sao chép"), "c", "copy:"), (tr("Dán"), "v", "paste:"),
      (tr("Chọn hết"), "a", "selectAll:"),
    ] { edit.addItem(withTitle: t, action: NSSelectorFromString(a), keyEquivalent: k) }
    edit.addItem(withTitle: tr("Cài đặt…"), action: #selector(openShortcuts), keyEquivalent: ",").target = self
    edit.addItem(withTitle: tr("Giới thiệu Chớp"), action: #selector(openAbout), keyEquivalent: "").target = self
    edit.addItem(.separator())
    edit.addItem(withTitle: tr("Thoát Chớp"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    NSApp.mainMenu = main
    Login.configureOnce()
    if editors.isEmpty && !atLogin { showHome() }
  }
  func makeStatusMenu() -> NSMenu {
    let menu = NSMenu()
    menu.delegate = self
    for (i, name) in modes.enumerated() {
      if [7, 9, 10].contains(i) { menu.addItem(.separator()) }
      if i == 10 {
        let settings = menu.addItem(withTitle: tr("Cài đặt…"), action: #selector(openShortcuts), keyEquivalent: ",")
        settings.target = self
        settings.tag = 100
        settings.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: nil)
        let about = menu.addItem(withTitle: tr("Giới thiệu Chớp"), action: #selector(openAbout), keyEquivalent: "")
        about.target = self
        about.tag = 101
        about.image = NSImage(systemSymbolName: "info.circle", accessibilityDescription: nil)
      }
      let m = menu.addItem(
        withTitle: name + shortcut(i), action: #selector(selectItem(_:)), keyEquivalent: "")
      m.tag = i
      m.target = self
      m.image = NSImage(systemSymbolName: symbols[i], accessibilityDescription: nil)
    }
    return menu
  }
  func shortcut(_ i: Int) -> String {
    guard let shortcut = bindings[i] else { return "" }
    return "      " + shortcut.label + (failed.contains(i) ? tr(" (trùng phím)") : "")
  }
  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.item(withTag: 4)?.title = (timer == nil ? modes[4] : tr("Dừng và ghép ảnh")) + shortcut(4)
  }
  @objc func selectItem(_ m: NSMenuItem) { go(m.tag) }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    showHome()
    return true
  }
  func application(_ sender: NSApplication, openFile filename: String) -> Bool {
    guard let img = NSImage(contentsOfFile: filename)?.pixels() else { return false }
    show(img)
    return true
  }
  func showHome() {
    if home == nil {
      home = NSWindow(
        contentRect: R(x: 0, y: 0, width: 460, height: 496),
        styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
      home.isReleasedWhenClosed = false
      home.titlebarAppearsTransparent = true
      home.titleVisibility = .hidden
      let v = home.contentView!
      let title = NSTextField(labelWithString: "Chớp")
      title.font = .systemFont(ofSize: 32, weight: .heavy)
      let hint = NSTextField(labelWithString: tr("Chụp và chỉnh sửa ngay trên Mac"))
      hint.textColor = .secondaryLabelColor
      let logo = NSImageView(image: NSApp.applicationIconImage)
      width(logo, 72)
      logo.heightAnchor.constraint(equalToConstant: 72).isActive = true
      let header = NSStackView(views: [title, hint])
      header.orientation = .vertical
      header.alignment = .leading
      header.spacing = 2
      let stack = NSStackView(views: [row([logo, header], gap: 12)])
      stack.orientation = .vertical
      stack.spacing = 9
      for i in 0...8 {
        let b = ActionButton(modes[i] + shortcut(i), symbols[i]) { app.go(i) }
        b.bezelStyle = .rounded
        b.controlSize = .large
        width(b, 364)
        if i == 0 { b.keyEquivalent = "\r" }
        homeButtons.append(b)
        stack.addArrangedSubview(b)
      }
      let auto = NSButton(
        checkboxWithTitle: tr("Tự cuộn khi chụp trang dài"), target: self,
        action: #selector(toggleAuto(_:)))
      stack.addArrangedSubview(auto)
      stack.addArrangedSubview(row([
        ActionButton(tr("Cài đặt…"), "gearshape") { app.openShortcuts() },
        ActionButton(tr("Giới thiệu Chớp"), "info.circle") { app.openAbout() },
      ]))
      let tip = NSTextField(labelWithString: tr("Đóng bảng này, Chớp vẫn chạy trên thanh menu."))
      tip.textColor = .secondaryLabelColor
      tip.font = .systemFont(ofSize: 12)
      stack.addArrangedSubview(tip)
      stack.translatesAutoresizingMaskIntoConstraints = false
      v.addSubview(stack)
      NSLayoutConstraint.activate([
        stack.centerXAnchor.constraint(equalTo: v.centerXAnchor),
        stack.centerYAnchor.constraint(equalTo: v.centerYAnchor, constant: 9),
      ])
      home.setContentSize(S(width: 460, height: max(496, stack.fittingSize.height + 60)))
      home.center()
    }
    NSApp.activate(ignoringOtherApps: true)
    home.makeKeyAndOrderFront(nil)
  }
  func show(_ image: NSImage) {
    home?.orderOut(nil)
    let editor = Editor(image)
    editors.append(editor)
    NSApp.activate(ignoringOtherApps: true)
    editor.makeKeyAndOrderFront(nil)
    editor.makeFirstResponder(editor.canvas)
  }
  func read(_ img: NSImage, to clipboard: NSPasteboard = .general) {
    ocrRequest += 1
    let request = ocrRequest
    if timer == nil { status.button?.title = " OCR" }
    DispatchQueue.global(qos: .userInitiated).async {
      let result = Result { try img.recognize() }
      DispatchQueue.main.async {
        guard self.ocrRequest == request else { return }
        if self.timer == nil { self.status.button?.title = "" }
        switch result {
        case .success(let s) where !s.isEmpty:
          guard copyText(s, to: clipboard) else {
            alert(tr("Không sao chép được văn bản. Hãy thử lại."))
            return
          }
          guard self.timer == nil else { return }
          self.status.button?.title = " ✓"
          DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            guard self.ocrRequest == request, self.status.button?.title == " ✓" else { return }
            self.status.button?.title = ""
          }
        case .failure(let e): alert(e.localizedDescription)
        default: alert(tr("Không tìm thấy chữ hoặc mã QR."))
        }
      }
    }
  }
  func go(_ i: Int) {
    if i == 10 {
      NSApp.terminate(nil)
      return
    }
    if timer != nil {
      if i == 4 { stop() }
      return
    }
    guard mode == -1, NSApp.modalWindow == nil else { return }
    if i == 9 {
      showHome()
      return
    }
    if i == 7 {
      if let img = loadPhoto() { show(img) }
      return
    }
    if i == 8 {
      if let img = NSImage(pasteboard: .general)?.pixels() {
        show(img)
      } else {
        alert(tr("Không có ảnh hợp lệ trong bộ nhớ tạm."))
      }
      return
    }
    guard CGPreflightScreenCaptureAccess() || CGRequestScreenCaptureAccess() else {
      alert(
        tr("Cho phép Chớp trong Cài đặt hệ thống → Quyền riêng tư & Bảo mật → Ghi màn hình và âm thanh hệ thống. Sau đó thoát và mở lại Chớp.")
      )
      return
    }
    mode = i
    if i == 3 { ocrSource = NSWorkspace.shared.frontmostApplication }
    aboutWindow?.orderOut(nil)
    preferences.orderOut(nil)
    home?.orderOut(nil)
    if [0, 3, 4].contains(i) || (i == 6 && last == nil) {
      NSApp.activate(ignoringOtherApps: true)
      for screen in NSScreen.screens {
        let w = PickerWindow(
          contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false
        w.backgroundColor = .clear
        w.isOpaque = false
        w.level = .screenSaver
        w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let v = Picker(frame: R(origin: .zero, size: screen.frame.size))
        w.contentView = v
        pickers.append(w)
        w.makeKeyAndOrderFront(nil)
        w.makeFirstResponder(v)
      }
    } else {
      schedule()
    }
  }
  func cancel() {
    pickers.forEach { $0.orderOut(nil) }
    pickers = []
    mode = -1
    if let source = ocrSource {
      ocrSource = nil
      if NSApp.isActive, source.processIdentifier != ProcessInfo.processInfo.processIdentifier,
        !source.isTerminated {
        NSApp.yieldActivation(to: source)
        source.activate(options: [])
      }
    }
  }
  func selected(_ rect: R) {
    let i = mode
    cancel()
    guard rect.width >= 2, rect.height >= 2 else { return }
    if i == 4 && min(rect.width, rect.height) < 80 {
      alert(tr("Chọn vùng cuộn rộng và cao ít nhất 80 điểm."))
      return
    }
    last = rect
    mode = i
    schedule()
  }
  func schedule() {
    let i = mode
    DispatchQueue.main.asyncAfter(deadline: .now() + (i == 5 ? 5 : 0.22)) {
      self.capture { img in
        self.mode = -1
        guard let img else {
          if i != 2 {
            alert(tr("Không chụp được. Kiểm tra quyền ghi màn hình và kích thước vùng chụp."))
          }
          return
        }
        if i == 3 { self.read(img) } else if i == 4 { self.begin(img) } else { self.show(img) }
      }
    }
  }
  func capture(_ done: @escaping (NSImage?) -> Void) {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent(
      UUID().uuidString + ".png")
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
    var args = ["-x"]
    if mode == 2 {
      args += ["-i", "-w", "-o"]
    } else if [1, 5].contains(mode) {
      args += ["-m"]
    } else if let r = last {
      args += ["-R\(Int(r.minX)),\(Int(r.minY)),\(Int(r.width)),\(Int(r.height))"]
    }
    p.arguments = args + [file.path]
    p.terminationHandler = { process in
      let image = process.terminationStatus == 0 ? NSImage(contentsOf: file)?.pixels() : nil
      try? FileManager.default.removeItem(at: file)
      DispatchQueue.main.async { done(image) }
    }
    do { try p.run() } catch { done(nil) }
  }
  var busy = false, automatic = false, still = 0
  @objc func toggleAuto(_ sender: NSButton) {
    automatic = sender.state == .on
    if automatic && !CGPreflightPostEventAccess() && !CGRequestPostEventAccess() {
      automatic = false
      sender.state = .off
      alert(
        tr("Để cuộn tự động, cho phép Chớp trong Cài đặt hệ thống → Quyền riêng tư & Bảo mật → Trợ năng rồi bật lại tuỳ chọn này.")
      )
    }
  }
  func scrollStep() {
    guard automatic, let rect = last,
      let event = CGEvent(
        scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: -Int32(rect.height / 3),
        wheel2: 0, wheel3: 0)
    else { return }
    event.location = CGPoint(x: rect.midX, y: rect.midY)
    event.post(tap: .cghidEventTap)
  }
  func begin(_ img: NSImage) {
    still = 0
    previous = img
    combined = img
    frames = 1
    attempts = 0
    status.button?.title = tr(" Dừng · ") + "1"
    scrollStep()
    timer = Timer.scheduledTimer(withTimeInterval: 0.55, repeats: true) { t in
      if self.busy { return }
      self.busy = true
      self.capture { next in
        self.busy = false
        guard self.timer === t else { return }
        self.attempts += 1
        guard self.attempts < 180, let next, let prev = self.previous else {
          self.stop()
          return
        }
        guard let d = displacement(prev, next) else {
          if self.automatic {
            self.stop()
            alert(tr("Không xác định được phần trùng. Hãy thử chọn vùng không có thanh cố định."))
          } else {
            self.status.button?.title = tr(" Cuộn lại ↑")
          }
          return
        }
        self.still = d == 0 ? self.still + 1 : 0
        if self.automatic && self.still >= 3 {
          self.stop()
          return
        }
        if d > 0 {
          guard let merged = self.combined?.join(next, drop: next.size.height - CGFloat(d)) else {
            self.stop()
            return
          }
          self.combined = merged
          self.previous = next
          self.frames += 1
        }
        self.scrollStep()
        self.status.button?.title = tr(" Dừng · ") + String(self.frames)
      }
    }
  }
  func stop() {
    timer?.invalidate()
    timer = nil
    status.button?.title = ""
    if let combined { show(combined) }
    previous = nil
    combined = nil
  }
}
let app = Controller()
let application = NSApplication.shared
application.delegate = app
application.setActivationPolicy(.accessory)
#if TESTING
  try testChop()
#else
  application.run()
#endif
