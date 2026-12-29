import Cocoa

enum Language {
  static var english = UserDefaults.standard.string(forKey: "interfaceLanguage") == "en"
  static let translations: [String: String] = [
    "Chụp vùng": "Capture Area",
    "Toàn màn hình": "Capture Full Screen",
    "Chụp cửa sổ": "Capture Window",
    "Đọc chữ / QR": "Read Text / QR",
    "Chụp cuộn": "Scrolling Capture",
    "Hẹn giờ 5 giây": "5-Second Timer",
    "Chụp lại vùng trước": "Repeat Area Capture",
    "Mở ảnh…": "Open Image…",
    "Ảnh từ bộ nhớ tạm": "Load from Clipboard",
    "Bảng điều khiển": "Control Panel",
    "Thoát Chớp": "Quit Chớp",
    "Tự cuộn xuống   ·   Dừng từ menu Chớp": "Auto-scrolling   ·   Stop from the Chớp menu",
    "Cuộn chậm xuống   ·   Dừng từ menu Chớp": "Scroll slowly   ·   Stop from the Chớp menu",
    "Kéo chọn vùng chụp   ·   Esc để huỷ": "Drag to select an area   ·   Esc to cancel",
    "Cài đặt…": "Settings…",
    "Giới thiệu Chớp": "About Us",
    "Xem trên GitHub": "View on GitHub",
    "Phiên bản": "Version",
    "Bản dựng": "Build",
    "Tác giả": "Author",
    "Chớp giúp bạn chụp, chú thích và chia sẻ ảnh màn hình ngay trên Mac.": "Chớp helps you capture, annotate and share screenshots right from your Mac.",
    "Quyền riêng tư": "Privacy",
    "Chớp xử lý ảnh, nhận dạng văn bản và đọc mã QR ngay trên máy của bạn.": "Chớp processes images, recognizes text and reads QR codes locally on your Mac.",
    "Chép thông tin phiên bản": "Copy version info",
    "Đã chép phiên bản": "Version copied",
    "Sửa": "Edit",
    "Cắt": "Cut",
    "Sao chép": "Copy",
    "Dán": "Paste",
    "Chọn hết": "Select All",
    " (trùng phím)": " (in use)",
    "Dừng và ghép ảnh": "Stop and Stitch",
    "Chụp và chỉnh sửa ngay trên Mac": "Capture and edit on your Mac",
    "Tự cuộn khi chụp trang dài": "Auto-scroll during scrolling capture",
    "Đóng bảng này, Chớp vẫn chạy trên thanh menu.": "Chớp stays in the menu bar when you close this panel.",
    "Không sao chép được văn bản. Hãy thử lại.": "Could not copy the text. Try again.",
    "Không tìm thấy chữ hoặc mã QR.": "No text or QR code found.",
    "Không có ảnh hợp lệ trong bộ nhớ tạm.": "No valid image on the clipboard.",
    "Cho phép Chớp trong Cài đặt hệ thống → Quyền riêng tư & Bảo mật → Ghi màn hình và âm thanh hệ thống. Sau đó thoát và mở lại Chớp.": "Allow Chớp in System Settings → Privacy & Security → Screen & System Audio Recording. Then quit and reopen Chớp.",
    "Chọn vùng cuộn rộng và cao ít nhất 80 điểm.": "Choose a scrolling area at least 80 points wide and 80 points tall.",
    "Không chụp được. Kiểm tra quyền ghi màn hình và kích thước vùng chụp.": "Capture failed. Check screen recording access and the capture area size.",
    "Để cuộn tự động, cho phép Chớp trong Cài đặt hệ thống → Quyền riêng tư & Bảo mật → Trợ năng rồi bật lại tuỳ chọn này.": "Allow Chớp in System Settings → Privacy & Security → Accessibility, then turn on auto-scroll again.",
    " Dừng · ": " Stop · ",
    "Không xác định được phần trùng. Hãy thử chọn vùng không có thanh cố định.": "Could not match the images. Try excluding fixed toolbars from the selection.",
    " Cuộn lại ↑": " Scroll back ↑",
    "Cắt ảnh": "Crop",
    "Mũi tên": "Arrow",
    "Đường thẳng": "Line",
    "Bút": "Pen",
    "Khung": "Rectangle",
    "Elip": "Ellipse",
    "Chữ": "Text",
    "Số thứ tự": "Counter",
    "Đánh dấu": "Highlight",
    "Làm mờ": "Blur",
    "Ô vuông": "Pixelate",
    "Xoá bằng màu cạnh": "Erase with Edge Color",
    "Che kín": "Redact",
    "Đo khoảng cách": "Measure",
    "Lấy màu HEX": "Pick HEX Color",
    "Chèn ảnh": "Overlay Image",
    "Đã chép ": "Copied ",
    "Hệ thống": "System",
    "Bo tròn": "Rounded",
    "Kiểu chữ": "Typeface",
    "In đậm": "Bold",
    "Giảm cỡ chữ": "Decrease font size",
    "Tăng cỡ chữ": "Increase font size",
    "Enter để xong · Shift + Enter xuống dòng · Esc để huỷ": "Return to finish · Shift + Return for a new line · Esc to cancel",
    "   ·   Bấm để chép": "   ·   Click to copy",
    "Áp dụng": "Apply",
    "Huỷ": "Cancel",
    "Độ dày nét và cỡ chữ": "Stroke width and font size",
    "Độ đậm ảnh chèn": "Overlay opacity",
    "Biến đổi": "Transform",
    "Đổi kích thước…": "Resize…",
    "Nền chuyển màu": "Gradient Background",
    "Nền theo màu bút": "Use Pen Color as Background",
    "Ghép dọc…": "Stack Vertically…",
    "Ghép ngang…": "Join Horizontally…",
    "Xoay 90°": "Rotate 90°",
    "Xuất JPEG…": "Export JPEG…",
    "Xuất PDF…": "Export PDF…",
    "Chữ / QR": "Text / QR",
    "Ghim": "Pin",
    "Lưu PNG": "Save PNG",
    "Vừa khung": "Fit",
    "Ảnh vượt giới hạn 60 triệu điểm ảnh.": "Image exceeds the 60-megapixel limit.",
    "Chiều rộng mới (px) · giữ tỉ lệ": "New width (px) · keep aspect ratio",
    "Ảnh quá lớn": "Image too large",
    "Không sao chép được ảnh. Hãy thử lại.": "Could not copy the image. Try again.",
    "Đã sao chép ảnh": "Image copied",
    "Đã lưu ": "Saved ",
    "Chớp · Ghim": "Chớp · Pinned",
    "Kéo để chèn ảnh": "Drag to place the image",
    "Khởi động cùng macOS": "Open at Login",
    "Chớp · Cài đặt": "Chớp · Settings",
    "Phím tắt toàn hệ thống": "Global Shortcuts",
    "Bấm vào ô rồi nhấn tổ hợp mới. Esc để huỷ.": "Click a field and press a shortcut. Esc to cancel.",
    "Đóng cửa sổ sau khi sao chép ảnh": "Close the window after copying an image",
    "Đổi phím ": "Change shortcut for ",
    "Xoá phím ": "Clear shortcut for ",
    "Khôi phục mặc định": "Restore Defaults",
    "Xong": "Done",
    "Nhấn tổ hợp…": "Press shortcut…",
    "Chưa gán": "Not Set",
    "Phím màu đỏ đang bị ứng dụng khác sử dụng. Hãy chọn tổ hợp khác.": "Shortcuts in red are in use by another app. Choose a different shortcut.",
    "Thay đổi được lưu tự động.": "Changes are saved automatically.",
    "Dùng ⌘, ⌥ hoặc ⌃ cùng một chữ cái hoặc chữ số.": "Use ⌘, ⌥ or ⌃ with a letter or number.",
    "Không đăng ký được tổ hợp này. Đã giữ lại phím cũ.": "Shortcut unavailable. Your previous shortcut is unchanged.",
    "Cần ⌘, ⌥ hoặc ⌃ kèm chữ cái hoặc chữ số. Esc để huỷ.": "Use ⌘, ⌥ or ⌃ with a letter or number. Esc to cancel.",
    "Tổ hợp này đã dùng cho “": "Shortcut already assigned to “",
    "”. Chọn phím khác.": "”. Choose another shortcut.",
    "Không thể cập nhật mục đăng nhập. Mở Chớp từ Applications và thử lại trong Cài đặt.": "Could not update login items. Open Chớp from Applications and try again in Settings.",
    "Mở khi đăng nhập · Cần cho phép trong macOS": "Open at Login · Requires macOS approval",
    "Chọn": "Select",
    "Hoàn tác": "Undo",
    "Làm lại": "Redo",
    "Xuất": "Export",
    "Thu nhỏ": "Zoom out",
    "Phóng to": "Zoom in",
    "Điểm ảnh thật": "Actual pixels",
    "Kéo để chọn vùng": "Drag to select an area",
    "Màu tuỳ chỉnh": "Custom color",
    "Cỡ chữ": "Font size",
    "Cỡ số": "Size",
    "Độ đậm": "Opacity",
    "Cường độ": "Strength",
    "Nét": "Stroke",
    "Đầu đặc": "Filled arrow",
    "Đầu mở": "Open arrow",
    "Hai đầu": "Double arrow",
    "Viền": "Outline",
    "Tô kín": "Fill",
    "Bấm vào chú thích để sửa hoặc kéo để di chuyển.": "Click an annotation to edit it or drag to move it.",
    "Bấm vào một điểm để chép mã màu HEX.": "Click a pixel to copy its HEX color.",
    "Kéo trên nền đồng màu để xoá bằng màu ở cạnh trái.": "Drag over a plain background to erase using the left edge color.",
    "Kéo để che kín nội dung.": "Drag to cover private details.",
    "Sửa chữ": "Edit text",
    "Nhân đôi": "Duplicate",
    "Xoá": "Delete",
    "Phím": "Key",
    "Chỉnh bốn góc, nhấn Enter để cắt": "Adjust the corners and press Return to crop",
    "Giữ Shift để vẽ ngang hoặc dọc": "Hold Shift for horizontal or vertical lines",
    "Giữ Shift để khoá tỉ lệ": "Hold Shift to lock the aspect ratio",
    "Bấm trên ảnh để đặt chú thích": "Click the image to place an annotation",
    "Giữ phím cách và kéo để di chuyển ảnh": "Hold Space and drag to pan",
    "Kéo hoặc dùng phím mũi tên để di chuyển": "Drag or use the arrow keys to move",
    "Ngôn ngữ": "Language",
  ]
}

func tr(_ text: String) -> String {
  Language.english ? Language.translations[text] ?? text : text
}

extension ShortcutPanel {
  @objc func changeLanguage(_ sender: NSPopUpButton) {
    cancelRecording()
    Language.english = sender.indexOfSelectedItem == 1
    UserDefaults.standard.set(Language.english ? "en" : "vi", forKey: "interfaceLanguage")
    app.refreshLanguage()
    let origin = frame.origin
    orderOut(nil)
    app.preferences = ShortcutPanel()
    app.preferences.setFrameOrigin(origin)
    app.openShortcuts()
  }
}

extension Controller {
  func refreshLanguage() {
    let labels = Language.english ? Language.translations :
      Dictionary(uniqueKeysWithValues: Language.translations.map { ($1, $0) })
    func update(_ view: NSView) {
      if let tip = view.toolTip, let translated = labels[tip] { view.toolTip = translated }
      if let popup = view as? NSPopUpButton {
        for item in popup.itemArray { item.title = labels[item.title] ?? item.title }
        popup.synchronizeTitleAndSelectedItem()
      } else if let button = view as? NSButton {
        if let title = labels[button.title] { button.title = title }
      } else if let field = view as? NSTextField, let title = labels[field.stringValue] {
        field.stringValue = title
      } else if view is NSStackView {
        view.subviews.forEach(update)
      }
    }
    home?.contentView?.subviews.forEach(update)
    for (i, button) in homeButtons.enumerated() { button.title = modes[i] + shortcut(i) }
    for item in status?.menu?.items ?? [] where !item.isSeparatorItem {
      if modes.indices.contains(item.tag) { item.title = modes[item.tag] + shortcut(item.tag) }
      else { item.title = labels[item.title] ?? item.title }
    }
    aboutWindow?.refreshLanguage()
    if let menu = NSApp.mainMenu?.items.first?.submenu {
      menu.title = tr("Sửa")
      for item in menu.items where !item.isSeparatorItem { item.title = labels[item.title] ?? item.title }
    }
    for pin in pins { pin.title = tr("Chớp · Ghim") }
    for editor in editors { editor.reloadStudio() }
  }
}
