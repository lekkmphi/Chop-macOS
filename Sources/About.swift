import Cocoa

extension Controller {
  @objc func openAbout() {
    guard timer == nil, mode == -1 else { return }
    if aboutWindow == nil { aboutWindow = AboutWindow() }
    NSApp.activate(ignoringOtherApps: true)
    aboutWindow?.makeKeyAndOrderFront(nil)
  }
}

final class AboutWindow: NSWindow {
  let version = NSTextField(labelWithString: "")
  let author = NSTextField(labelWithString: "")
  let repository = URL(string: "https://github.com/lekkmphi/Chop-macOS")!
  let github = StudioButton("", "arrow.up.right.square", width: 196, kind: .subtle)
  private let summary = NSTextField(wrappingLabelWithString: "")
  private let privacy = NSTextField(labelWithString: "")
  private let details = NSTextField(wrappingLabelWithString: "")
  private let copyButton = StudioButton("", "doc.on.doc", width: 212, kind: .subtle)
  private let done = StudioButton("", width: 86, kind: .primary)
  private let stack = NSStackView()
  private var resetCopy: DispatchWorkItem?

  init() {
    super.init(contentRect: R(x: 0, y: 0, width: 424, height: 340),
      styleMask: [.titled, .closable], backing: .buffered, defer: false)
    isReleasedWhenClosed = false
    titlebarAppearsTransparent = true
    backgroundColor = Studio.paper
    let icon = NSImageView(image: NSApp.applicationIconImage)
    width(icon, 78)
    icon.heightAnchor.constraint(equalToConstant: 78).isActive = true
    let name = NSTextField(labelWithString: "Chớp")
    name.font = .systemFont(ofSize: 32, weight: .heavy)
    name.textColor = Studio.ink
    version.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium)
    version.textColor = Studio.secondary
    author.font = .systemFont(ofSize: 14, weight: .semibold)
    author.textColor = Studio.accent
    let brand = NSStackView(views: [name, version, author])
    brand.orientation = .vertical
    brand.alignment = .leading
    brand.spacing = 3
    github.toolTip = repository.absoluteString
    github.run = { [repository] in NSWorkspace.shared.open(repository) }
    let separator = NSBox()
    separator.boxType = .separator
    let lock = NSImageView(image: NSImage(systemSymbolName: "lock.shield", accessibilityDescription: nil)!)
    lock.contentTintColor = Studio.accent
    privacy.font = .systemFont(ofSize: 14, weight: .semibold)
    privacy.textColor = Studio.accent
    let privacyRow = row([lock, privacy], gap: 5)
    summary.font = .systemFont(ofSize: 15)
    summary.textColor = Studio.ink
    details.font = .systemFont(ofSize: 13)
    details.textColor = Studio.secondary
    let actions = row([copyButton, NSView(), done])
    for view in [summary, separator, details, actions] { width(view, 368) }
    copyButton.run = { [weak self] in self?.copyVersion() }
    done.keyEquivalent = "\r"
    done.run = { [weak self] in self?.close() }
    stack.orientation = .vertical
    stack.alignment = .leading
    stack.spacing = 16
    for view in [row([icon, brand], gap: 12), summary, github, separator, privacyRow, details, actions] {
      stack.addArrangedSubview(view)
    }
    stack.setCustomSpacing(8, after: summary)
    stack.setCustomSpacing(5, after: privacyRow)
    stack.setCustomSpacing(22, after: details)
    stack.translatesAutoresizingMaskIntoConstraints = false
    let content = contentView!
    content.addSubview(stack)
    NSLayoutConstraint.activate([
      stack.centerXAnchor.constraint(equalTo: content.centerXAnchor),
      stack.centerYAnchor.constraint(equalTo: content.centerYAnchor, constant: 4),
    ])
    refreshLanguage()
    center()
  }

  func refreshLanguage() {
    resetCopy?.cancel()
    title = tr("Giới thiệu Chớp")
    let info = Bundle.main.infoDictionary
    let release = info?["CFBundleShortVersionString"] as? String ?? "—"
    let build = info?["CFBundleVersion"] as? String ?? "—"
    version.stringValue = "\(tr("Phiên bản")) \(release)   ·   \(tr("Bản dựng")) \(build)"
    author.stringValue = tr("Tác giả") + " · Lê Kim Phi"
    github.title = tr("Xem trên GitHub")
    github.setAccessibilityLabel(github.title)
    summary.stringValue = tr("Chớp giúp bạn chụp, chú thích và chia sẻ ảnh màn hình ngay trên Mac.")
    privacy.stringValue = tr("Quyền riêng tư")
    details.stringValue = tr("Chớp xử lý ảnh, nhận dạng văn bản và đọc mã QR ngay trên máy của bạn.")
    copyButton.title = tr("Chép thông tin phiên bản")
    done.title = tr("Xong")
    copyButton.setAccessibilityLabel(copyButton.title)
    done.setAccessibilityLabel(done.title)
    contentView?.layoutSubtreeIfNeeded()
    setContentSize(S(width: 424, height: stack.fittingSize.height + 44))
  }

  func copyVersion(to clipboard: NSPasteboard = .general) {
    guard copyText("Chớp · macOS · " + version.stringValue, to: clipboard) else {
      NSSound.beep()
      return
    }
    resetCopy?.cancel()
    copyButton.title = tr("Đã chép phiên bản")
    let reset = DispatchWorkItem { [weak self] in
      self?.copyButton.title = tr("Chép thông tin phiên bản")
    }
    resetCopy = reset
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: reset)
  }

  override func cancelOperation(_ sender: Any?) { close() }
}
