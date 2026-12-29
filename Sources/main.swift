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
    w.title = tr("回线", "Retrace")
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
        guard let self, self.m.panel == nil,
          e.window === self.window || (e.window == nil && self.window.isKeyWindow),
          e.modifierFlags.intersection([.command, .option, .control, .shift]).isEmpty
        else { return e }
        if let editor = self.window.firstResponder as? NSTextView, editor.hasMarkedText() {
          return e
        }
        switch Int(e.keyCode) {
        case kVK_DownArrow: self.m.step(1)
        case kVK_UpArrow: self.m.step(-1)
        case kVK_Return, kVK_ANSI_KeypadEnter:
          if !e.isARepeat { self.m.openCurrent() }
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
  @objc func chooseLanguage(_ sender: NSMenuItem) {
    guard let code = sender.representedObject as? String else { return }
    let defaults = UserDefaults.standard
    if code.isEmpty {
      defaults.removeObject(forKey: "RetraceLanguage")
    } else {
      defaults.set(code, forKey: "RetraceLanguage")
    }
    for entry in sender.menu?.items ?? [] { entry.state = entry === sender ? .on : .off }
    let alert = NSAlert()
    alert.messageText = tr("下次启动时切换语言", "Language changes on next launch")
    alert.informativeText = tr(
      "先复制需要保留的临时草稿，再按 ⌘Q 退出并重新打开回线。",
      "Copy any drafts you want to keep before quitting with ⌘Q and reopening Retrace.")
    alert.addButton(withTitle: tr("知道了", "OK"))
    alert.runModal()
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
    let main = add(tr("回线", "Retrace"))
    item(main, tr("关于回线与使用说明", "About Retrace & Help"), #selector(guide), "/")
    let language = NSMenu(title: "Language / 语言")
    main.addItem(withTitle: language.title, action: nil, keyEquivalent: "").submenu = language
    let selected = UserDefaults.standard.string(forKey: "RetraceLanguage") ?? ""
    for (code, title) in [("", "System / 跟随系统"), ("en", "English"), ("zh-Hans", "简体中文")] {
      let option = language.addItem(
        withTitle: title, action: #selector(chooseLanguage(_:)), keyEquivalent: "")
      option.target = self
      option.representedObject = code
      option.state = code == selected ? .on : .off
    }
    main.addItem(.separator())
    main.addItem(
      withTitle: tr("隐藏回线", "Hide Retrace"), action: #selector(NSApplication.hide(_:)),
      keyEquivalent: "h")
    item(main, tr("退出回线", "Quit Retrace"), #selector(quit), "q")
    let edit = add(tr("编辑", "Edit"))
    for (s, a, k) in [
      (tr("撤销", "Undo"), "undo:", "z"), (tr("重做", "Redo"), "redo:", "Z"),
      (tr("剪切", "Cut"), "cut:", "x"), (tr("复制", "Copy"), "copy:", "c"),
      (tr("粘贴", "Paste"), "paste:", "v"), (tr("全选", "Select All"), "selectAll:", "a"),
    ] {
      edit.addItem(withTitle: s, action: NSSelectorFromString(a), keyEquivalent: k)
    }
    let navigation = add(tr("会话", "Sessions"))
    item(navigation, tr("协作台", "Board"), #selector(board), "1")
    item(navigation, tr("搜索", "Search"), #selector(find), "k")
    item(navigation, tr("刷新", "Refresh"), #selector(refresh), "r")
    let windowMenu = add(tr("窗口", "Window"))
    windowMenu.addItem(
      withTitle: tr("最小化", "Minimize"), action: #selector(NSWindow.performMiniaturize(_:)),
      keyEquivalent: "m")
    windowMenu.addItem(
      withTitle: tr("关闭窗口", "Close Window"), action: #selector(NSWindow.performClose(_:)),
      keyEquivalent: "w")
    NSApp.windowsMenu = windowMenu
    NSApp.mainMenu = bar
    status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    status.button?.image = NSImage(
      systemSymbolName: "water.waves", accessibilityDescription: tr("回线", "Retrace"))
    status.button?.toolTip = tr("回线", "Retrace")
    let menu = NSMenu()
    item(menu, tr("打开回线", "Show Retrace"), #selector(show))
    item(menu, tr("协作台", "Board"), #selector(board))
    item(menu, tr("使用说明", "Help"), #selector(guide))
    menu.addItem(.separator())
    item(menu, tr("退出回线", "Quit Retrace"), #selector(quit), "q")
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
