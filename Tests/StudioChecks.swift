import Cocoa
import UniformTypeIdentifiers

func checkStudio(_ source: NSImage) throws {
  let window = Editor(source)
  let canvas = window.canvas
  let clipboard = NSPasteboard.withUniqueName()
  defer { clipboard.releaseGlobally() }
  window.imagePasteboard = clipboard
  let original = ShortcutPanel.closeAfterCopy
  defer { ShortcutPanel.closeAfterCopy = original }
  ShortcutPanel.closeAfterCopy = false
  window.setContentSize(S(width: 960, height: 650))
  window.contentView!.layoutSubtreeIfNeeded()
  func drag(_ a: P, _ b: P, shift: Bool = false) {
    func event(_ type: NSEvent.EventType, _ point: P) -> NSEvent {
      NSEvent.mouseEvent(
        with: type, location: canvas.convert(point, to: nil),
        modifierFlags: shift ? .shift : [], timestamp: 0, windowNumber: window.windowNumber,
        context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
    }
    canvas.mouseDown(with: event(.leftMouseDown, a))
    canvas.mouseDragged(with: event(.leftMouseDragged, b))
    canvas.mouseUp(with: event(.leftMouseUp, b))
  }
  window.buttons[Tool.rect.rawValue].performClick(nil)
  precondition(canvas.tool == .rect)
  drag(P(x: 20, y: 20), P(x: 100, y: 150), shift: true)
  precondition(
    window.artwork.marks[0].bounds.size == S(width: 80, height: 80),
    "\(window.artwork.marks[0].bounds)")
  window.choose(.select)
  drag(P(x: 20, y: 30), P(x: 30, y: 35))
  precondition(
    canvas.selected == 0 && window.artwork.marks[0].first == P(x: 30, y: 25),
    "selection: \(String(describing:canvas.selected)), mark: \(window.artwork.marks[0].first)")
  window.setColor(.blue)
  precondition(window.artwork.marks[0].style.color == NSColor.blue)
  drag(P(x: 110, y: 105), P(x: 145, y: 145))
  precondition(window.artwork.marks[0].bounds == R(x: 30, y: 25, width: 115, height: 120))
  canvas.duplicateSelected()
  precondition(window.artwork.marks.count == 2 && canvas.selected == 1)
  canvas.deleteSelected()
  precondition(window.artwork.marks.count == 1)
  window.undoEdit(false)
  precondition(window.artwork.marks.count == 2)
  window.choose(.crop)
  drag(P(x: 5, y: 5), P(x: 140, y: 200))
  precondition(window.cropButton.isEnabled && canvas.photo.size == source.size)
  drag(P(x: 140, y: 200), P(x: 150, y: 205))
  drag(P(x: 80, y: 80), P(x: 85, y: 85))
  precondition(canvas.crop == R(x: 10, y: 10, width: 145, height: 200))
  window.copyPhoto()
  precondition(NSImage(pasteboard: clipboard)?.size == S(width: 145, height: 200))
  for type in [UTType.png, .jpeg, .pdf] {
    let bytes = window.exportData(type)!
    precondition(NSImage(data: bytes)?.size == S(width: 145, height: 200))
  }
  window.cropButton.performClick(nil)
  precondition(window.artwork.marks.isEmpty && canvas.photo.size == S(width: 145, height: 200))
  window.undoEdit(false)
  precondition(window.artwork.marks.count == 2 && canvas.photo.size == source.size)
  window.choose(.arrow)
  drag(P(x: 10, y: 50), P(x: 220, y: 180))
  window.choose(.select)
  drag(P(x: 220, y: 180), P(x: 220, y: 180))
  drag(P(x: 220, y: 180), P(x: 200, y: 290))
  precondition(window.artwork.marks.last?.last == P(x: 200, y: 290))
  window.choose(.blur)
  drag(P(x: 35, y: 50), P(x: 75, y: 80))
  precondition(window.artwork.marks.isEmpty)
  window.undoEdit(false)
  precondition(window.artwork.marks.count == 3)
  window.choose(.text)
  drag(P(x: 40, y: 300), P(x: 40, y: 300))
  let input = canvas.inlineText!
  precondition(window.firstResponder === input && window.artwork.marks.count == 3)
  input.insertText("Chớp", replacementRange: input.selectedRange())
  window.changeFontSize(NSTextField(string: "28"))
  precondition(input.font?.pointSize == 28 && input.string == "Chớp")
  func key(_ code: UInt16, _ string: String, _ flags: NSEvent.ModifierFlags = []) -> NSEvent {
    NSEvent.keyEvent(
      with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0,
      windowNumber: window.windowNumber, context: nil, characters: string,
      charactersIgnoringModifiers: string, isARepeat: false, keyCode: code)!
  }
  input.keyDown(with: key(36, "\r", .shift))
  input.insertText("Tiếng Việt", replacementRange: input.selectedRange())
  precondition(input.string == "Chớp\nTiếng Việt")
  let entered = input.textOrigin
  input.keyDown(with: key(36, "\r"))
  precondition(canvas.inlineText == nil && window.artwork.marks.count == 4)
  let label = window.artwork.marks[3]
  precondition(label.first == entered && label.text == "Chớp\nTiếng Việt")
  precondition(label.style.fontSize == 28 && label.bounds.height > 50)
  window.choose(.select)
  canvas.select(3)
  canvas.editText()
  let edit = canvas.inlineText!
  edit.insertText("!", replacementRange: edit.selectedRange())
  window.setFontSize(54)
  edit.keyDown(with: key(53, "\u{1b}"))
  precondition(canvas.inlineText == nil && window.artwork.marks[3].text == label.text)
  precondition(window.artwork.marks[3].style.fontSize == 28)
  canvas.editText()
  window.setFontSize(36)
  window.setColor(.red)
  canvas.inlineText!.insertText("!", replacementRange: canvas.inlineText!.selectedRange())
  window.copyPhoto()
  precondition(window.artwork.marks.count == 4 && canvas.inlineText == nil)
  precondition(window.artwork.marks[3].style.fontSize == 36)
  precondition(window.artwork.marks[3].text.hasSuffix("!"))
  window.undoEdit(false)
  precondition(window.artwork.marks[3].text == label.text)
  window.choose(.text)
  canvas.beginText(at: P(x: 1, y: 1))
  canvas.finishText()
  precondition(window.artwork.marks.count == 4)
  print("Inline labels, Vietnamese multiline input, size, cancel, copy and undo passed")
  for english in [true, false] {
    Language.english = english
    window.reloadStudio()
    for tool in Tool.allCases {
      window.choose(tool, pasted: source)
      window.contentView!.layoutSubtreeIfNeeded()
      precondition(window.context.frame.width <= 930)
    }
  }
  print("Studio controls, drag, crop, clipboard and PNG/JPEG/PDF passed")
}
