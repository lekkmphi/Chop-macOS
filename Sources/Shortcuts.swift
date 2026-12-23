import Carbon
import Cocoa

extension Controller {
  @objc func openShortcuts() {
    guard timer == nil, mode == -1 else { return }
    NSApp.activate(ignoringOtherApps: true)
    preferences.refresh()
    preferences.makeKeyAndOrderFront(nil)
  }

  func unregisterBindings() {
    for ref in hotkeys { UnregisterEventHotKey(ref) }
    hotkeys.removeAll()
  }

  func registerBindings() {
    unregisterBindings()
    failed.removeAll()
    for (i, shortcut) in bindings {
      var ref: EventHotKeyRef?
      let result = RegisterEventHotKey(
        UInt32(shortcut.code), UInt32(shortcut.modifiers),
        EventHotKeyID(signature: 0x4348_4F50, id: UInt32(i)), GetApplicationEventTarget(), 0, &ref)
      if result == noErr, let ref { hotkeys.append(ref) }
      else { failed.insert(i) }
    }
    for item in status?.menu?.items ?? [] where !item.isSeparatorItem && modes.indices.contains(item.tag) {
      item.title = modes[item.tag] + shortcut(item.tag)
    }
    for (i, button) in homeButtons.enumerated() { button.title = modes[i] + shortcut(i) }
  }
}

class ShortcutPanel: NSWindow, NSWindowDelegate {
  static let closeKey = "closeAfterImageCopy"
  static var closeAfterCopy: Bool {
    get { UserDefaults.standard.object(forKey: closeKey) as? Bool ?? true }
    set { UserDefaults.standard.set(newValue, forKey: closeKey) }
  }
  @objc func setCloseAfterCopy(_ sender: NSButton) {
    Self.closeAfterCopy = sender.state == .on
  }
  static let storageKey = "captureShortcuts.v1"
  static func load(from defaults: UserDefaults) -> [Int: CaptureShortcut] {
    guard let data = defaults.data(forKey: storageKey),
      let keys = try? JSONDecoder().decode([Int: CaptureShortcut].self, from: data),
      keys.allSatisfy({ (0...9).contains($0.key) && (0...127).contains($0.value.code)
        && (1...65535).contains($0.value.modifiers) })
    else { return captureShortcuts }
    return keys
  }

  var recording: Int?
  let loginToggle = NSButton(checkboxWithTitle: tr("Khởi động cùng macOS"), target: nil, action: nil)
  var fields = [ActionButton]()
  var clears = [ActionButton]()
  let message = NSTextField(labelWithString: "")
  init() {
    super.init(contentRect: R(x: 0,y: 0,width: 480,height: 540),
      styleMask: [.titled,.closable],backing: .buffered,defer: false)
    title = tr("Chớp · Cài đặt")
    isReleasedWhenClosed = false
    delegate = self
    let titleLabel = NSTextField(labelWithString: tr("Phím tắt toàn hệ thống"))
    titleLabel.font = .systemFont(ofSize: 21, weight: .bold)
    let tip = NSTextField(labelWithString: tr("Bấm vào ô rồi nhấn tổ hợp mới. Esc để huỷ."))
    tip.textColor = .secondaryLabelColor
    let toggle = NSButton(checkboxWithTitle: tr("Đóng cửa sổ sau khi sao chép ảnh"), target: self,
      action: #selector(setCloseAfterCopy(_:)))
    toggle.state = Self.closeAfterCopy ? .on : .off
    loginToggle.target = self
    loginToggle.action = #selector(changeLogin(_:))
    refreshLogin()
    let language = NSPopUpButton(frame: .zero, pullsDown: false)
    language.addItems(withTitles: ["Tiếng Việt", "English"])
    language.selectItem(at: Language.english ? 1 : 0)
    language.target = self
    language.action = #selector(changeLanguage(_:))
    let languageRow = row([NSTextField(labelWithString: tr("Ngôn ngữ")), language])
    let stack = NSStackView(views: [languageRow, loginToggle, toggle, titleLabel, tip])
    stack.setCustomSpacing(18, after: toggle)
    stack.orientation = .vertical
    stack.spacing = 9
    stack.setCustomSpacing(18, after: tip)
    for i in 0...9 {
      let icon = NSImageView(image: NSImage(systemSymbolName: symbols[i], accessibilityDescription: nil) ?? NSImage())
      icon.contentTintColor = .systemTeal
      width(icon,24)
      let name = NSTextField(labelWithString: modes[i])
      width(name,184)
      let button = ActionButton("") { [weak self] in self?.start(i) }
      button.setAccessibilityLabel(tr("Đổi phím ") + modes[i])
      width(button,155)
      let clear = ActionButton("", "xmark.circle") { [weak self] in
        var next = app.bindings
        next[i] = nil
        self?.apply(next)
      }
      clear.toolTip = tr("Xoá phím ") + modes[i]
      clear.isBordered = false
      width(clear,25)
      fields.append(button)
      clears.append(clear)
      stack.addArrangedSubview(row([icon,name,button,clear]))
    }
    message.font = .systemFont(ofSize: 12)
    message.alignment = .center
    message.maximumNumberOfLines = 2
    width(message,430)
    message.heightAnchor.constraint(equalToConstant: 34).isActive = true
    stack.addArrangedSubview(message)
    let reset = ActionButton(tr("Khôi phục mặc định"), "arrow.counterclockwise") { [weak self] in
      self?.apply(captureShortcuts)
    }
    let done = ActionButton(tr("Xong")) { [weak self] in self?.close() }
    done.keyEquivalent = "\r"
    stack.addArrangedSubview(row([reset,done],gap: 32))
    stack.translatesAutoresizingMaskIntoConstraints = false
    contentView!.addSubview(stack)
    stack.centerXAnchor.constraint(equalTo: contentView!.centerXAnchor).isActive = true
    stack.centerYAnchor.constraint(equalTo: contentView!.centerYAnchor).isActive = true
    setContentSize(S(width: 480, height: stack.fittingSize.height + 44))
    center()
  }

  func refresh(_ warning: String? = nil) {
    for (i, field) in fields.enumerated() {
      field.title = recording == i ? tr("Nhấn tổ hợp…") : app.bindings[i]?.label ?? tr("Chưa gán")
      field.contentTintColor = app.failed.contains(i) ? .systemRed : nil
      clears[i].isEnabled = app.bindings[i] != nil
    }
    let error = warning ?? (app.failed.isEmpty ? nil : tr("Phím màu đỏ đang bị ứng dụng khác sử dụng. Hãy chọn tổ hợp khác."))
    message.textColor = error == nil ? .secondaryLabelColor : .systemRed
    message.stringValue = error ?? (recording == nil ? tr("Thay đổi được lưu tự động.") : tr("Dùng ⌘, ⌥ hoặc ⌃ cùng một chữ cái hoặc chữ số."))
  }

  func start(_ i: Int) {
    // Release our own global keys while recording so duplicates reach this window.
    app.unregisterBindings()
    recording = i
    refresh()
  }

  func cancelRecording() {
    guard recording != nil else { return }
    recording = nil
    app.registerBindings()
    refresh()
  }
  func windowDidResignKey(_ notification: Notification) { cancelRecording() }
  func windowWillClose(_ notification: Notification) { cancelRecording() }

  func apply(_ next: [Int: CaptureShortcut], changed: Int? = nil) {
    let previous = app.bindings
    recording = nil
    app.bindings = next
    app.registerBindings()
    if let changed, app.failed.contains(changed) {
      app.bindings = previous
      app.registerBindings()
      refresh(tr("Không đăng ký được tổ hợp này. Đã giữ lại phím cũ."))
      return
    }
    UserDefaults.standard.set(try? JSONEncoder().encode(next), forKey: Self.storageKey)
    refresh()
  }

  override func sendEvent(_ event: NSEvent) {
    guard event.type == .keyDown, let i = recording else { super.sendEvent(event); return }
    if event.keyCode == 53 { cancelRecording(); return }
    let flags = event.modifierFlags
    let code = Int(event.keyCode)
    guard !flags.intersection([.command,.control,.option]).isEmpty,
      let char = event.characters(byApplyingModifiers: [])?.uppercased(),
      char.range(of: "^[A-Z0-9]$",options: .regularExpression) != nil
    else { refresh(tr("Cần ⌘, ⌥ hoặc ⌃ kèm chữ cái hoặc chữ số. Esc để huỷ.")); return }
    var mask = 0, label = ""
    for (flag, value, glyph) in [(NSEvent.ModifierFlags.control,controlKey,"⌃"),
      (.option,optionKey,"⌥"),(.shift,shiftKey,"⇧"),(.command,cmdKey,"⌘")] where flags.contains(flag) {
      mask |= value
      label += glyph
    }
    if let other = app.bindings.first(where: {
      $0.key != i && $0.value.code == code && $0.value.modifiers == mask
    }) {
      refresh(tr("Tổ hợp này đã dùng cho “") + modes[other.key] + tr("”. Chọn phím khác."))
      return
    }
    var next = app.bindings
    next[i] = CaptureShortcut(code: code, modifiers: mask, label: label + char)
    apply(next, changed: i)
  }
}
