// 本文件实现用于验证 CUA 的原生权限演示应用及最初的沙箱样本应用。
// Permission Demo 打开 TextEdit 容器的目录句柄，交由 macOS 请求跨 App 数据权限。
// Data Owner 保留最初的沙箱样本准备入口，仅在自身容器内创建演示文件。
import AppKit
import Darwin
import Foundation

/// 读取应用资源中的中英文界面文案。
func localized(_ key: String) -> String {
  NSLocalizedString(key, comment: "")
}

/// 在后台创建或打开演示文件，返回适合在界面显示的执行结果。
/// 该函数只访问演示应用的专用文件，不读取文件内容。
func performDemoOperation(ownerIdentifier: String) -> String {
  #if DATA_OWNER
    // 沙箱应用的 Application Support 由系统映射到自己的容器。
    let supportDirectory = FileManager.default.urls(
      for: .applicationSupportDirectory, in: .userDomainMask
    ).first!
    let fixtureDirectory = supportDirectory.appendingPathComponent(
      "CUAAppDataDemo", isDirectory: true
    )
    let markerURL = fixtureDirectory.appendingPathComponent("marker.txt")
    do {
      try FileManager.default.createDirectory(
        at: fixtureDirectory, withIntermediateDirectories: true
      )
      try Data("CUA app data permission demo fixture\n".utf8).write(to: markerURL)
      NSLog("Demo fixture created")
      return localized("fixture.ready")
    } catch {
      NSLog("Demo fixture creation failed: %@", error.localizedDescription)
      return localized("operation.failed") + "\n" + error.localizedDescription
    }
  #else
    // 使用 TextEdit 的应用数据容器探测跨应用数据权限。
    let protectedDirectory = FileManager.default.homeDirectoryForCurrentUser
      .appendingPathComponent("Library/Containers", isDirectory: true)
      .appendingPathComponent("com.apple.TextEdit/Data", isDirectory: true)
    // 仅打开目录描述符，避免枚举文件名或读取用户文件内容。
    let descriptor = Darwin.open(protectedDirectory.path, O_RDONLY | O_DIRECTORY)
    if descriptor < 0 {
      let error = NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
      NSLog("Demo app data access failed: %@", error.localizedDescription)
      return localized("operation.failed") + "\n" + error.localizedDescription
    }
    if Darwin.close(descriptor) != 0 {
      let error = NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
      NSLog("Demo directory handle close failed: %@", error.localizedDescription)
      return localized("operation.failed") + "\n" + error.localizedDescription
    }
    NSLog("Demo app data access succeeded")
    return localized("access.allowed")
  #endif
}

/// 管理演示窗口与操作按钮，文件操作在后台运行以保持界面可响应。
@MainActor
final class DemoDelegate: NSObject, NSApplicationDelegate {
  // 保存窗口引用，避免创建后被释放。
  private var window: NSWindow?
  // 显示请求状态以及系统返回的错误。
  private let statusLabel = NSTextField(wrappingLabelWithString: localized("status.ready"))
  // 请求执行期间禁用按钮，避免同一权限请求被重复发起。
  private let requestButton = NSButton(
    title: localized("button.request"), target: nil, action: nil
  )

  /// 创建窗口，Owner 自动准备样本，Probe 等待用户点击请求按钮。
  func applicationDidFinishLaunching(_ notification: Notification) {
    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 570, height: 300),
      styleMask: [.titled, .closable, .miniaturizable],
      backing: .buffered,
      defer: false
    )
    window.title = localized("window.title")
    window.center()
    let descriptionLabel = NSTextField(
      wrappingLabelWithString: localized("description")
    )
    descriptionLabel.font = .systemFont(ofSize: 15)
    statusLabel.font = .systemFont(ofSize: 14)
    statusLabel.setAccessibilityIdentifier("demo.status")
    requestButton.target = self
    requestButton.action = #selector(requestAccess)
    requestButton.bezelStyle = .rounded
    requestButton.setAccessibilityIdentifier("demo.request")
    let stackView = NSStackView(views: [descriptionLabel, requestButton, statusLabel])
    stackView.orientation = .vertical
    stackView.alignment = .leading
    stackView.spacing = 22
    stackView.translatesAutoresizingMaskIntoConstraints = false
    window.contentView!.addSubview(stackView)
    NSLayoutConstraint.activate([
      stackView.leadingAnchor.constraint(
        equalTo: window.contentView!.leadingAnchor, constant: 28
      ),
      stackView.trailingAnchor.constraint(
        equalTo: window.contentView!.trailingAnchor, constant: -28
      ),
      stackView.topAnchor.constraint(
        equalTo: window.contentView!.topAnchor, constant: 30
      ),
    ])
    self.window = window
    window.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
    #if DATA_OWNER
      requestButton.isHidden = true
      requestAccess()
    #endif
  }

  /// 发起本轮操作，在回调中显示真实结果。
  @objc private func requestAccess() {
    requestButton.isEnabled = false
    statusLabel.stringValue = localized("status.requesting")
    let ownerIdentifier =
      Bundle.main.object(forInfoDictionaryKey: "DemoOwnerBundleIdentifier") as? String
      ?? ""
    guard !ownerIdentifier.isEmpty else {
      statusLabel.stringValue = localized("configuration.invalid")
      requestButton.isEnabled = true
      NSLog("Demo owner identifier is missing")
      return
    }
    DispatchQueue.global(qos: .utility).async {
      let result = performDemoOperation(ownerIdentifier: ownerIdentifier)
      DispatchQueue.main.async {
        self.statusLabel.stringValue = result
        self.requestButton.isEnabled = true
      }
    }
  }

  /// 关闭演示窗口时退出本演示应用。
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    true
  }
}

/// 用真实 .app 身份进入主线程上的 AppKit 事件循环。
@main
struct DemoMain {
  /// 在主线程初始化应用，并在事件循环期间保留 delegate。
  @MainActor
  static func main() {
    let application = NSApplication.shared
    let delegate = DemoDelegate()
    application.delegate = delegate
    application.setActivationPolicy(.regular)
    withExtendedLifetime(delegate) {
      application.run()
    }
  }
}
