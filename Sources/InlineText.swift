import Cocoa

// Use AppKit's text input system so marked text, Vietnamese input and clipboard
// operations work inside the magnified canvas.
final class InlineText: NSTextView {
  var anchor = P.zero
  private(set) var textOrigin = P.zero
  var markIndex: Int?
  weak var canvas: Canvas?

  func configure(_ owner: Canvas, anchor: P, index: Int?, text: String) {
    self.canvas = owner
    self.anchor = anchor
    markIndex = index
    drawsBackground = false
    isRichText = false
    importsGraphics = false
    allowsUndo = true
    isAutomaticQuoteSubstitutionEnabled = false
    isAutomaticDashSubstitutionEnabled = false
    isAutomaticSpellingCorrectionEnabled = false
    isHorizontallyResizable = false
    isVerticallyResizable = false
    minSize = .zero
    maxSize = S(width: owner.bounds.width, height: owner.bounds.height)
    textContainerInset = .zero
    textContainer?.lineFragmentPadding = 0
    textContainer?.widthTracksTextView = false
    textContainer?.heightTracksTextView = false
    textContainer?.containerSize = S(width: owner.bounds.width, height: 1_000_000)
    string = text
    setAccessibilityLabel(tr("Chữ"))
    refreshStyle()
  }

  private let history = UndoManager()
  override var undoManager: UndoManager? { history }
  func refreshStyle() {
    guard let canvas else { return }
    let style = canvas.style
    font = style.font
    textColor = style.color
    typingAttributes = [.font: style.font, .foregroundColor: style.color]
    insertionPointColor = style.color
    layoutText()
  }
  override func didChangeText() {
    super.didChangeText()
    layoutText()
  }
  func layoutText() {
    guard let canvas, let manager = layoutManager, let container = textContainer else { return }
    manager.ensureLayout(for: container)
    let used = manager.usedRect(for: container)
    let height = max(manager.defaultLineHeight(for: canvas.style.font), ceil(used.height))
    let length = min(canvas.bounds.width, ceil(used.width) + 4)
    let x = min(anchor.x, canvas.bounds.width - length)
    let y = max(0, min(canvas.bounds.height - height, anchor.y - height))
    textOrigin = P(x: x, y: y)
    // Keep the insertion point at the click even when the empty editor is wider.
    frame = R(
      x: x, y: y, width: min(canvas.bounds.width - x, max(length, canvas.style.fontSize * 1.6)),
      height: min(height, canvas.bounds.height))
    canvas.needsDisplay = true
  }
  override func insertNewline(_ sender: Any?) { canvas?.finishText() }
  override func cancelOperation(_ sender: Any?) { canvas?.finishText(cancel: true) }
  override func keyDown(with event: NSEvent) {
    if event.keyCode == 53 && !hasMarkedText() {
      canvas?.finishText(cancel: true)
      return
    }
    if !hasMarkedText() && [36, 76].contains(event.keyCode) {
      if !event.modifierFlags.intersection([.shift, .option]).isEmpty {
        insertText("\n", replacementRange: selectedRange())
      } else {
        canvas?.finishText()
      }
      return
    }
    super.keyDown(with: event)
  }
}

extension Canvas {
  func beginText(at point: P, index: Int? = nil) {
    let existing = index.map { editor.artwork.marks[$0] }
    if let existing { style = existing.style }
    selected = index
    let anchor =
      existing.map { P(x: $0.first.x, y: $0.bounds.maxY) }
      ?? P(x: point.x, y: min(bounds.height, point.y + style.fontSize * 0.6))
    let input = InlineText(frame: R(origin: point, size: S(width: 1, height: 1)))
    inlineText = input
    addSubview(input)
    input.configure(self, anchor: anchor, index: index, text: existing?.text ?? "")
    editor.refreshControls()
    window?.makeFirstResponder(input)
    input.setSelectedRange(NSRange(location: (input.string as NSString).length, length: 0))
    needsDisplay = true
  }

  func finishText(cancel: Bool = false) {
    guard let input = inlineText else { return }
    inlineText = nil
    input.unmarkText()
    window?.makeFirstResponder(self)
    let string = input.string
    let index = input.markIndex
    let old = index.map { editor.artwork.marks[$0] }
    input.removeFromSuperview()
    needsDisplay = true
    if cancel || (old == nil && string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
      if let old { style = old.style }
      editor.refreshControls()
      return
    }
    var next = editor.artwork
    if let index, string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      next.marks.remove(at: index)
      editor.commit(next)
      return
    }
    let value = Annotation(
      tool: .text, points: [input.textOrigin], style: style, text: string,
      image: nil, textLimit: bounds.width)
    if let index, let old {
      if old.text == value.text, old.style.font == style.font, old.style.color == style.color {
        editor.refreshControls()
        return
      }
      next.marks[index] = value
    } else {
      next.marks.append(value)
    }
    editor.styles[.text] = style
    editor.commit(next, selecting: tool == .select ? index : nil)
  }
}
