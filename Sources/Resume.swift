import AppKit

private func quoted(_ value: String) -> String {
  "'" + value.replacingOccurrences(of: "'", with: "'\\''", options: .literal) + "'"
}

extension Story {
  var resumeLabel: String {
    agent == .claude
      ? tr("在 Claude Code 打开", "Open in Claude Code") : tr("在 Codex 打开", "Open in Codex")
  }
  var validSession: Bool {
    (agent != .claude || id.hasPrefix("claude:")) && rawID.utf8.count == 36
      && UUID(uuidString: rawID) != nil
  }
  var resumeArguments: String { (agent == .claude ? "--resume " : "resume ") + rawID }
  var resumeCommand: String? {
    guard validSession, cwd.hasPrefix("/"), cwd.rangeOfCharacter(from: .controlCharacters) == nil
    else { return nil }
    return "cd -- \(quoted(cwd)) && \(agent.cli) \(resumeArguments)"
  }
}

extension Agent {
  var cli: String { self == .claude ? "claude" : "codex" }

  // Dock launches don't inherit nvm's PATH. Resolve before entering the project.
  func executable(user: URL = home, system: [String] = ["/opt/homebrew/bin", "/usr/local/bin"])
    -> URL?
  {
    let nvm = user.appendingPathComponent(".nvm/versions/node")
    let versions = (try? fm.contentsOfDirectory(atPath: nvm.path)) ?? []
    var dirs = [".local/bin", ".volta/bin", ".npm-global/bin", ".bun/bin", ".asdf/shims"]
      .map { user.appendingPathComponent($0) }
    dirs += system.map { URL(fileURLWithPath: $0) }
    dirs += versions.filter { $0.hasPrefix("v") }
      .sorted { $0.compare($1, options: .numeric) == .orderedDescending }
      .map { nvm.appendingPathComponent($0).appendingPathComponent("bin") }
    for dir in dirs where !dir.path.contains(":") {
      let candidate = dir.appendingPathComponent(cli)
      var isDir: ObjCBool = false
      if fm.fileExists(atPath: candidate.path, isDirectory: &isDir), !isDir.boolValue,
        fm.isExecutableFile(atPath: candidate.path)
      {
        return candidate
      }
    }
    return nil
  }
}

struct SessionOpener {
  typealias Completion = (Bool) -> Void
  var desktop: (URL, @escaping Completion) -> Void = { link, done in
    guard let app = NSWorkspace.shared.urlForApplication(toOpen: link),
      Bundle(url: app)?.bundleIdentifier == "com.openai.codex"
    else {
      done(false)
      return
    }
    open(link, with: app, done: done)
  }
  var executable: (Agent) -> URL? = { $0.executable() }
  var terminal: (URL, @escaping Completion) -> Void = { script, done in
    open(
      script, with: URL(fileURLWithPath: "/System/Applications/Utilities/Terminal.app"), done: done)
  }

  private static func open(_ url: URL, with app: URL, done: @escaping Completion) {
    NSWorkspace.shared.open([url], withApplicationAt: app, configuration: .init()) {
      running, error in
      DispatchQueue.main.async { done(running != nil && error == nil) }
    }
  }

  func resume(_ s: Story, inTerminal: Bool = false, finish: @escaping (String?) -> Void) {
    guard s.validSession else {
      finish(tr("会话 ID 无效，请刷新", "Invalid session ID. Refresh and try again."))
      return
    }
    if !inTerminal, s.agent == .codex, let link = URL(string: s.link) {
      desktop(link) { opened in
        if opened { finish(nil) } else { resume(s, inTerminal: true, finish: finish) }
      }
      return
    }
    var directory: ObjCBool = false
    guard s.resumeCommand != nil, fm.fileExists(atPath: s.cwd, isDirectory: &directory),
      directory.boolValue
    else {
      finish(tr("原工作目录不可用，请检查路径", "Original working folder unavailable. Check its path."))
      return
    }
    guard let binary = executable(s.agent) else {
      finish(
        tr(
          "未找到 \(s.agent.cli)，请右键复制续接命令",
          "\(s.agent.cli) not found. Right-click to copy the resume command."))
      return
    }
    let failure = tr(
      "无法打开终端，请右键复制续接命令", "Cannot open Terminal. Right-click to copy the resume command.")
    do {
      let script = try Self.makeScript(s, binary)
      terminal(script) { opened in
        if !opened { try? fm.removeItem(at: script.deletingLastPathComponent()) }
        finish(opened ? nil : failure)
      }
    } catch { finish(failure) }
  }

  // Terminal opens the file directly. Never interpolate messages or replay recorded commands.
  private static func makeScript(_ s: Story, _ binary: URL) throws -> URL {
    let folder = fm.temporaryDirectory.appendingPathComponent("Retrace-" + UUID().uuidString)
    let script = folder.appendingPathComponent("Resume.command")
    let key = s.agent == .claude ? "CLAUDE_CONFIG_DIR" : "CODEX_HOME"
    let config =
      ProcessInfo.processInfo.environment[key].flatMap {
        $0.hasPrefix("/") ? "export \(key)=\(quoted($0))" : nil
      } ?? ""
    let text = """
      #!/bin/bash -p
      /bin/rm -f -- "$0"
      /bin/rmdir -- "${0%/*}"
      export PATH=\(quoted(binary.deletingLastPathComponent().path)):"$PATH"
      \(config)
      builtin cd -- \(quoted(s.cwd)) || exit 1
      exec \(quoted(binary.path)) \(s.resumeArguments)

      """
    try fm.createDirectory(
      at: folder, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
    guard
      fm.createFile(
        atPath: script.path, contents: Data(text.utf8), attributes: [.posixPermissions: 0o700])
    else {
      try? fm.removeItem(at: folder)
      throw CocoaError(.fileWriteUnknown)
    }
    return script
  }
}
