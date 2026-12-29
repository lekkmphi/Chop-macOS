import Cocoa
import Carbon

func testChop() throws {
  Language.english = false
  app.bindings = captureShortcuts
  let panel = app.preferences
  let prior = UserDefaults.standard.data(forKey: ShortcutPanel.storageKey)
  defer { UserDefaults.standard.set(prior, forKey: ShortcutPanel.storageKey) }
  panel.apply([:])
  precondition(ShortcutPanel.load(from: .standard).isEmpty)
  let custom = CaptureShortcut(code: kVK_ANSI_K, modifiers: controlKey | optionKey | shiftKey, label: "⌃⌥⇧K")
  panel.apply([4: custom], changed: 4)
  precondition(ShortcutPanel.load(from: .standard) == [4: custom])
  precondition(panel.fields[4].title == custom.label)
  panel.start(2)
  panel.sendEvent(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [.control,.option,.shift],
    timestamp: 0, windowNumber: panel.windowNumber, context: nil, characters: "K",
    charactersIgnoringModifiers: "K", isARepeat: false, keyCode: UInt16(kVK_ANSI_K))!)
  precondition(panel.recording == 2 && panel.message.stringValue.contains("Chụp cuộn"))
  panel.cancelRecording()
  panel.apply(captureShortcuts)
  precondition(ShortcutPanel.load(from: .standard) == captureShortcuts)
  app.unregisterBindings()
  app.failed.removeAll()
  precondition(captureShortcuts.count == 3)
  for (mode, code, modifiers, label) in [
    (0, kVK_ANSI_2, cmdKey | shiftKey, "⇧⌘2"),
    (1, kVK_ANSI_1, cmdKey | shiftKey, "⇧⌘1"),
    (3, kVK_ANSI_O, cmdKey | controlKey | optionKey, "⌃⌥⌘O"),
  ] {
    precondition(captureShortcuts[mode]?.code == code)
    precondition(captureShortcuts[mode]?.modifiers == modifiers)
    precondition(app.shortcut(mode).hasSuffix(label))
  }
  let src = render(S(width: 320, height: 400)) { r in
    for i in 0..<400 {
      NSColor(
        deviceRed: CGFloat(i % 251) / 251, green: CGFloat(i * 31 % 197) / 197, blue: 0.1, alpha: 1
      ).setFill()
      R(x: 0, y: i, width: 320, height: 1).fill()
    }
  }
  let first = src.part(R(x: 0, y: 100, width: 320, height: 300))
  let second = src.part(R(x: 0, y: 0, width: 320, height: 300))
  precondition(displacement(first, second) == 100)
  precondition(displacement(first, first) == 0)
  let result = first.join(second, drop: 200)!
  precondition(result.size == src.size)
  for i in 0..<400 {
    let p = P(x: 30, y: i)
    precondition(result.color(p).hex == src.color(p).hex)
  }
  let e = Editor(src)
  let originalClose = UserDefaults.standard.object(forKey: ShortcutPanel.closeKey)
  defer { UserDefaults.standard.set(originalClose, forKey: ShortcutPanel.closeKey) }
  UserDefaults.standard.removeObject(forKey: ShortcutPanel.closeKey)
  precondition(ShortcutPanel.closeAfterCopy)
  let testEditor = Editor(src)
  let clipboard = NSPasteboard.withUniqueName()
  defer { clipboard.releaseGlobally() }
  testEditor.imagePasteboard = clipboard
  testEditor.makeKeyAndOrderFront(nil)
  ShortcutPanel.closeAfterCopy = false
  testEditor.copyPhoto()
  precondition(testEditor.isVisible && NSImage(pasteboard: clipboard) != nil)
  clipboard.clearContents()
  ShortcutPanel.closeAfterCopy = true
  let copyEvent = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command,
    timestamp: 0, windowNumber: testEditor.windowNumber, context: nil, characters: "c",
    charactersIgnoringModifiers: "c", isARepeat: false, keyCode: UInt16(kVK_ANSI_C))!
  precondition(testEditor.performKeyEquivalent(with: copyEvent))
  precondition(!testEditor.isVisible && NSImage(pasteboard: clipboard) != nil)
  e.contentView!.layoutSubtreeIfNeeded()
  print("editor", e.scroll.contentSize, e.scroll.magnification)
  precondition(e.scroll.contentSize.height > 300)
  for tool in Tool.allCases where tool != .pick {
    let v = e.canvas
    v.tool = tool
    v.overlay = second
    v.label = "Chớp"
    v.points = [P(x: 10, y: 20), P(x: 150, y: 125)]
    v.finish()
    if tool == .crop { precondition(v.photo.size == S(width: 140, height: 105)) }
    if tool == .cover {
      precondition(v.photo.color(P(x: 25, y: 30)).hex != src.color(P(x: 25, y: 30)).hex)
    }
    e.undoEdit(false)
    precondition(v.photo === src)
    e.undoEdit(true)
    e.undoEdit(false)
  }
  precondition(src.backdrop(nil)!.size.width > 320)
  try checkStudio(src)
  let sample = render(S(width: 640, height: 150)) { r in
    NSColor.white.setFill()
    r.fill()
    ("CHOP 2026" as NSString).draw(
      at: P(x: 35, y: 30),
      withAttributes: [.font: NSFont.systemFont(ofSize: 62), .foregroundColor: NSColor.black])
  }
  let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  item.isVisible = false
  app.status = item
  defer { NSStatusBar.system.removeStatusItem(item) }
  clipboard.clearContents()
  app.read(sample, to: clipboard)
  precondition(item.button?.title == " OCR")
  // Vision may compile its recognition model on first use in a fresh bundle.
  let deadline = Date().addingTimeInterval(90)
  while item.button?.title == " OCR" && Date() < deadline {
    RunLoop.main.run(until: Date().addingTimeInterval(0.02))
  }
  precondition(clipboard.string(forType: .string)?.contains("2026") == true)
  precondition(NSApp.modalWindow == nil && item.button?.title == " ✓")
  RunLoop.main.run(until: Date().addingTimeInterval(1.5))
  precondition(NSApp.modalWindow == nil && item.button?.title == "")
  precondition(clipboard.string(forType: .string)?.contains("2026") == true)
  print("OCR copied, no dialog, confirmation automatically cleared")
  app.showHome()
  item.menu = app.makeStatusMenu()
  let aboutMenu = item.menu!.item(withTitle: "Giới thiệu Chớp")!
  precondition(aboutMenu.action == #selector(Controller.openAbout))
  precondition(NSApp.sendAction(aboutMenu.action!, to: aboutMenu.target, from: aboutMenu))
  let about = app.aboutWindow!
  precondition(about.github.title == "Xem trên GitHub")
  precondition(about.github.toolTip == "https://github.com/lekkmphi/Chop-macOS")
  precondition(about.isVisible && about.title == "Giới thiệu Chớp" && NSApp.modalWindow == nil)
  precondition(about.author.stringValue == "Tác giả · Lê Kim Phi")
  if let release = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
    let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String {
    precondition(about.version.stringValue == "Phiên bản \(release)   ·   Bản dựng \(build)")
  }
  app.openAbout()
  precondition(app.aboutWindow === about)
  about.copyVersion(to: clipboard)
  precondition(clipboard.string(forType: .string) == "Chớp · macOS · " + about.version.stringValue)
  app.editors.append(e)
  let oldImage = e.canvas.photo
  Language.english = true
  app.refreshLanguage()
  precondition(aboutMenu.title == "About Us" && about.title == "About Us")
  precondition(about.author.stringValue == "Author · Lê Kim Phi")
  precondition(about.github.title == "View on GitHub")
  precondition(about.version.stringValue.hasPrefix("Version ") && about.version.stringValue.contains("Build "))
  precondition(item.menu!.item(withTitle: "Settings…") != nil)
  precondition(app.homeButtons[0].title.contains("Capture Area"))
  precondition(e.buttons[0].toolTip?.contains("Crop") == true)
  precondition(ShortcutPanel().title == "Chớp · Settings")
  Language.english = false
  app.refreshLanguage()
  precondition(aboutMenu.title == "Giới thiệu Chớp" && about.version.stringValue.hasPrefix("Phiên bản "))
  precondition(about.author.stringValue == "Tác giả · Lê Kim Phi")
  precondition(e.canvas.photo === oldImage && app.homeButtons[0].title.contains("Chụp vùng"))
  precondition(e.buttons[0].toolTip?.contains("Cắt ảnh") == true)
  for (i, window) in [app.home!, e, about].enumerated() {
    let view = window.contentView!
    view.layoutSubtreeIfNeeded()
    let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
    view.cacheDisplay(in: view.bounds, to: rep)
    try rep.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: "/tmp/chop-window-\(i).png"))
  }
  about.cancelOperation(nil)
  precondition(!about.isVisible)
  print("About Us menu, language, version copy and close passed", about.version.stringValue)
  print("PASS")
}
