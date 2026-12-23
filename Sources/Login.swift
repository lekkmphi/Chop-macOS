import Cocoa
import ServiceManagement

enum Login {
  static let configured = "loginItemConfigured"
  static let service = SMAppService.mainApp

  static func configureOnce() {
    guard !UserDefaults.standard.bool(forKey: configured) else { return }
    setEnabled(true)
  }

  static func setEnabled(_ enabled: Bool) {
    do {
      if enabled && service.status != .enabled && service.status != .requiresApproval {
        try service.register()
      } else if !enabled && service.status != .notRegistered {
        try service.unregister()
      }
      UserDefaults.standard.set(true, forKey: configured)
    } catch {
      alert(tr("Không thể cập nhật mục đăng nhập. Mở Chớp từ Applications và thử lại trong Cài đặt.") + "\n\n" + error.localizedDescription)
    }
  }
}

extension ShortcutPanel {
  func refreshLogin() {
    let status = Login.service.status
    loginToggle.state = status == .enabled ? .on : (status == .requiresApproval ? .mixed : .off)
    loginToggle.title = status == .requiresApproval
      ? tr("Mở khi đăng nhập · Cần cho phép trong macOS")
      : tr("Khởi động cùng macOS")
  }

  @objc func changeLogin(_ sender: NSButton) {
    if Login.service.status == .requiresApproval {
      SMAppService.openSystemSettingsLoginItems()
    } else {
      Login.setEnabled(sender.state == .on)
    }
    refreshLogin()
  }

  func windowDidBecomeKey(_ notification: Notification) { refreshLogin() }
}
