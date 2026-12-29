import Carbon.HIToolbox
import SwiftUI

final class Controller: NSObject, NSApplicationDelegate {
  let m = Model()
  var window: NSWindow!
  var status: NSStatusItem!
  var hotkey: EventHotKeyRef?
  var monitor: Any?
  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.appearance = NSAppearance(named: .aqua)
    let w = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 1180, height: 764),
      styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
      backing: .buffered, defer: false)
    window = w
    w.title = "回线"
    w.titlebarAppearsTransparent = true
    w.titleVisibility = .hidden
    w.isReleasedWhenClosed = false
    w.isMovableByWindowBackground = true
    w.tabbingMode = .disallowed
    w.contentMinSize = NSSize(width: 1020, height: 640)
    let view = NSHostingView(rootView: Workspace().environmentObject(m).ignoresSafeArea())
    w.contentView = view
    let screen = NSScreen.main?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1200, height: 800)
    w.setContentSize(
      NSSize(width: min(1200, screen.width - 24), height: min(776, screen.height - 18)))
    w.center()
    #if QA
      verify(self)
    #else
      w.setFrameAutosaveName("RetraceWindow")
      setupMenus()
      NotificationCenter.default.addObserver(
        forName: NSWindow.didResignKeyNotification, object: w, queue: .main
      ) { [weak self] _ in
        guard let self, self.m.panel == nil, NSApp.isActive else { return }
        self.m.leaveBoard()
      }
      registerKey()
      monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
        guard let self, self.window.isKeyWindow, self.m.panel == nil,
          e.modifierFlags.intersection([.command, .option, .control, .shift]).isEmpty
        else { return e }
        if let editor = self.window.firstResponder as? NSTextView, editor.hasMarkedText() {
          return e
        }
        switch Int(e.keyCode) {
        case kVK_DownArrow: self.m.step(1)
        case kVK_UpArrow: self.m.step(-1)
        case kVK_Return, kVK_ANSI_KeypadEnter:
          if self.m.pending?.isCancelled == false { self.m.filter() }
          self.m.openCurrent()
        case kVK_Escape:
          if self.m.query.isEmpty {
            self.window.orderOut(nil)
          } else {
            self.m.query = ""
            self.m.filter()
          }
        default: return e
        }
        return nil
      }
      Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { [weak self] _ in
        guard let self, self.window.occlusionState.contains(.visible),
          self.m.panel == nil, self.m.scope == .board
        else { return }
        self.m.refresh()
      }
      show()
    #endif
  }
  @objc func show() {
    NSApp.activate(ignoringOtherApps: true)
    if window.isMiniaturized { window.deminiaturize(nil) }
    window.makeKeyAndOrderFront(nil)
    if m.panel == nil { m.focus += 1 }
    if Date().timeIntervalSince(m.lastUpdate) > 12 { m.refresh() }
  }
  func applicationDidResignActive(_ notification: Notification) {
    #if !QA
      if window?.isVisible == true && m.panel == nil { m.leaveBoard() }
    #endif
  }
  func applicationWillTerminate(_ notification: Notification) {
    #if !QA
      if NSApp.isActive && window?.isVisible == true { m.leaveBoard() }
    #endif
  }
  func applicationDidBecomeActive(_ notification: Notification) {
    #if !QA
      if window != nil && Date().timeIntervalSince(m.lastUpdate) > 3 { m.refresh() }
    #endif
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    show()
    return true
  }
  @objc func find() {
    if m.panel == nil {
      m.searchWorkspace()
      show()
    }
  }
  @objc func refresh() { m.refresh(force: true) }
  @objc func board() {
    if m.panel == nil {
      m.change(.board)
      show()
    }
  }
  @objc func guide() {
    show()
    m.panel = .info
  }
  @objc func toggle() {
    if window.isKeyWindow && m.panel == nil { window.orderOut(nil) } else { show() }
  }
  @objc func quit() {
    if m.panel != nil {
      m.panel = nil
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { NSApp.terminate(nil) }
    } else {
      NSApp.terminate(nil)
    }
  }
  func setupMenus() {
    let bar = NSMenu()
    func add(_ title: String) -> NSMenu {
      let item = bar.addItem(withTitle: title, action: nil, keyEquivalent: "")
      let menu = NSMenu(title: title)
      item.submenu = menu
      return menu
    }
    func item(_ menu: NSMenu, _ name: String, _ action: Selector, _ key: String = "") {
      menu.addItem(withTitle: name, action: action, keyEquivalent: key).target = self
    }
    let main = add("回线")
    item(main, "关于回线与使用说明", #selector(guide), "/")
    main.addItem(.separator())
    main.addItem(withTitle: "隐藏回线", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
    item(main, "退出回线", #selector(quit), "q")
    let edit = add("编辑")
    for (s, a, k) in [
      ("撤销", "undo:", "z"), ("重做", "redo:", "Z"), ("剪切", "cut:", "x"), ("复制", "copy:", "c"),
      ("粘贴", "paste:", "v"), ("全选", "selectAll:", "a"),
    ] {
      edit.addItem(withTitle: s, action: NSSelectorFromString(a), keyEquivalent: k)
    }
    let navigation = add("会话")
    item(navigation, "协作台", #selector(board), "1")
    item(navigation, "搜索", #selector(find), "k")
    item(navigation, "刷新", #selector(refresh), "r")
    let windowMenu = add("窗口")
    windowMenu.addItem(
      withTitle: "最小化", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
    windowMenu.addItem(
      withTitle: "关闭窗口", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
    NSApp.windowsMenu = windowMenu
    NSApp.mainMenu = bar
    status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    status.button?.image = NSImage(systemSymbolName: "water.waves", accessibilityDescription: "回线")
    status.button?.toolTip = "回线"
    let menu = NSMenu()
    item(menu, "打开回线", #selector(show))
    item(menu, "协作台", #selector(board))
    item(menu, "使用说明", #selector(guide))
    menu.addItem(.separator())
    item(menu, "退出回线", #selector(quit), "q")
    status.menu = menu
  }
  func registerKey() {
    var type = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    let key = EventHotKeyID(signature: 0x4855_4C4E, id: 1)
    let rc = InstallEventHandler(
      GetApplicationEventTarget(),
      { _, event, ptr in
        guard let ptr else { return OSStatus(eventNotHandledErr) }
        let controller = Unmanaged<Controller>.fromOpaque(ptr).takeUnretainedValue()
        DispatchQueue.main.async { controller.toggle() }
        return noErr
      }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), nil)
    if rc == noErr {
      m.shortcut =
        RegisterEventHotKey(
          UInt32(kVK_Space), UInt32(controlKey | optionKey), key, GetApplicationEventTarget(), 0,
          &hotkey) == noErr
    }
  }
}
let app = NSApplication.shared
let delegate = Controller()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
