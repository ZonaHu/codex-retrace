import Foundation

private typealias Object = [String: Any]
private func object(_ raw: Data) -> Object? {
  try? JSONSerialization.jsonObject(with: raw) as? Object
}
extension Library {
  static func codexActivity(_ db: SQL, _ id: String, since: Date) throws -> Activity {
    var events = [Trace]()
    var count = 0
    var hasStart = false
    try db.read("PRAGMA table_info(thread_items)") {
      if $0(1) == "started_at_ms" { hasStart = true }
    }
    let startColumn = hasStart ? "coalesce(started_at_ms,created_at_ms)" : "created_at_ms"
    try db.read(
      """
      SELECT item_id,coalesce(completed_at_ms,created_at_ms),item_json,\(startColumn) FROM thread_items
      WHERE thread_id=? AND item_type IN ('fileChange','commandExecution')
      ORDER BY rollout_ordinal DESC LIMIT 161
      """, arg: id
    ) { get in
      count += 1
      guard count <= 160, let ms = Double(get(1)), ms >= since.timeIntervalSince1970 * 1000,
        let data = object(Data(get(2).utf8)), let status = data["status"] as? String
      else { return }
      let date = Date(timeIntervalSince1970: ms / 1000)
      if let changes = data["changes"] as? [Object], status == "completed" {
        for (n, change) in changes.enumerated() {
          guard let path = change["path"] as? String, path.hasPrefix("/") else { continue }
          let patch = (change["diff"] as? String).flatMap(Patch.unified)
          events.append(
            Trace(id: get(0) + ":\(n)", date: date, kind: .write(absolute(path, "/")), patch: patch)
          )
        }
      } else if let cmd = data["command"] as? String, let cwd = data["cwd"] as? String,
        let check = Check(cmd, cwd: cwd), let code = data["exitCode"] as? Int,
        status == "completed" || status == "failed"
      {
        events.append(
          Trace(
            id: get(0), date: date, kind: .test(check, code == 0),
            began: Double(get(3)).map { Date(timeIntervalSince1970: $0 / 1000) }.flatMap {
              $0 <= date && $0 >= since.addingTimeInterval(-86400) ? $0 : nil
            }))
      }
    }
    return Activity(events: events, partial: count > 160)
  }
}

private struct ClaudeLog {
  let id: String
  let parser: ISO8601DateFormatter
  let fallback: ISO8601DateFormatter
  var title = "", prompt = "", cwd = "", branch = "", status = ""
  var date = Date.distantPast
  var events = [Trace]()
  var turns = [Exchange]()
  var calls = [String: (Trace.Kind, Date, String)]()
  var questions = Set<String>()
  var ask = "", answer = "", turnID = ""
  var start = Date.distantPast
  mutating func finish() {
    if !ask.isEmpty || !answer.isEmpty {
      turns.append(Exchange(turnID, start, ask, answer, status))
    }
    ask = ""
    answer = ""
  }
  mutating func consume(_ line: Data) {
    guard let d = object(line), let type = d["type"] as? String,
      d["isSidechain"] as? Bool != true,
      (d["sessionId"] as? String ?? id).lowercased() == id
    else { return }
    if type == "custom-title" {
      title = d["customTitle"] as? String ?? title
      return
    }
    if type == "last-prompt" {
      prompt = d["lastPrompt"] as? String ?? prompt
      return
    }
    guard type == "user" || type == "assistant", let message = d["message"] as? Object,
      let time = d["timestamp"] as? String,
      let at = parser.date(from: time) ?? fallback.date(from: time),
      let directory = d["cwd"] as? String, directory.hasPrefix("/"),
      d["isMeta"] as? Bool != true
    else { return }
    let content = message["content"]
    let parts = content as? [Object] ?? []
    let text =
      (content as? String
      ?? parts.compactMap {
        $0["type"] as? String == "text" ? $0["text"] as? String : nil
      }.joined(separator: "\n")).trim
    date = max(date, at)
    cwd = directory
    if let b = d["gitBranch"] as? String { branch = b }
    let uuid = d["uuid"] as? String ?? time
    if type == "user" {
      var result = false
      for block in parts where block["type"] as? String == "tool_result" {
        result = true
        guard let key = block["tool_use_id"] as? String else { continue }
        questions.remove(key)
        guard let (call, began, atBranch) = calls.removeValue(forKey: key) else { continue }
        let failed = block["is_error"] as? Bool == true
        if case .test(let check, _) = call {
          events.append(
            Trace(
              id: uuid + ":" + key, date: at, kind: .test(check, !failed),
              began: began <= at ? began : nil, branchName: atBranch))
        } else if !failed {
          let result = d["toolUseResult"] as? Object
          let hunks = result?["structuredPatch"] as? [Object]
          let patch = parts.count == 1 ? hunks.flatMap(Patch.parse) : nil
          events.append(
            Trace(id: uuid + ":" + key, date: at, kind: call, patch: patch, branchName: atBranch))
        }
      }
      if !result && !text.isEmpty && !text.hasPrefix("<local-command-")
        && !text.hasPrefix("<command-name>")
      {
        if text.hasPrefix("[Request interrupted") {
          status = "interrupted"
          questions.removeAll()
          return
        }
        finish()
        questions.removeAll()
        turnID = uuid
        start = at
        ask = text.cut(6000)
      }
      status = "inProgress"
    } else {
      for block in parts where block["type"] as? String == "tool_use" {
        guard let key = block["id"] as? String, let name = block["name"] as? String,
          let input = block["input"] as? Object
        else { continue }
        if ["Edit", "Write", "MultiEdit", "NotebookEdit"].contains(name),
          let path = (input["file_path"] ?? input["notebook_path"]) as? String, !path.isEmpty
        {
          calls[key] = (.write(absolute(path, cwd)), at, branch)
        } else if name == "Bash", input["run_in_background"] as? Bool != true,
          let cmd = input["command"] as? String, let check = Check(cmd, cwd: cwd)
        {
          calls[key] = (.test(check, false), at, branch)
        } else if name == "AskUserQuestion" {
          questions.insert(key)
        }
      }
      if ["end_turn", "stop_sequence"].contains(message["stop_reason"] as? String ?? "") {
        status = "completed"
        questions.removeAll()
        if !text.isEmpty {
          if turnID.isEmpty {
            turnID = uuid
            start = at
          }
          answer = text.cut(12000)
        }
      } else {
        status = "inProgress"
      }
      if d["isApiErrorMessage"] as? Bool == true { status = "failed" }
    }
  }
  mutating func story(partial: Bool) -> Story? {
    guard !cwd.isEmpty else { return nil }
    if !questions.isEmpty { status = "question" }
    if ask.isEmpty && !prompt.isEmpty && turns.isEmpty {
      ask = prompt.cut(6000)
      if turnID.isEmpty {
        turnID = id
        start = date
      }
    }
    finish()
    let display = [title, turns.first?.ask ?? "", prompt, "Claude Code · " + String(id.prefix(8))]
      .first { !$0.trim.isEmpty }!
    return Story(
      id: "claude:" + id, title: display.line.cut(110), cwd: cwd, date: date,
      archived: false, messages: Array(turns.reversed().prefix(80)), files: [], agent: .claude,
      activity: Activity(
        status: status, branch: branch, events: events, partial: partial || turns.count > 80))
  }
}

// Only the tail of main transcripts is inspected. Never follow descendants or symlinks.
final class AgentReader {
  static let claudeRoot: URL = {
    if let dir = ProcessInfo.processInfo.environment["CLAUDE_CONFIG_DIR"], dir.hasPrefix("/") {
      return URL(fileURLWithPath: dir)
    }
    return home.appendingPathComponent(".claude")
  }()
  private let iso = ISO8601DateFormatter(), fallback = ISO8601DateFormatter()
  private struct Cached {
    let modified: Date, bytes: Int, story: Story?
  }
  private var cache = [URL: Cached]()
  private var codex = Library()
  private var stamp = [String]()
  private var loaded = Date.distantPast
  let cap = 1536 * 1024
  init() { iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds] }

  func transcript(_ url: URL, size: Int) -> Story? {
    let id = url.deletingPathExtension().lastPathComponent.lowercased()
    guard UUID(uuidString: id) != nil, let fd = try? FileHandle(forReadingFrom: url) else {
      return nil
    }
    defer { try? fd.close() }
    let offset = max(0, size - cap)
    guard (try? fd.seek(toOffset: UInt64(offset))) != nil,
      let data = try? fd.read(upToCount: cap)
    else { return nil }
    var log = ClaudeLog(id: id, parser: iso, fallback: fallback)
    var partial = offset > 0
    for (i, slice) in data.split(separator: 10, omittingEmptySubsequences: false).enumerated() {
      if (i == 0 && offset > 0) || slice.isEmpty { continue }
      if slice.count > 768 * 1024 {
        partial = true
        continue
      }
      let head = String(decoding: slice.prefix(60), as: UTF8.self)
      if head.hasPrefix("{\"type\":\"")
        && !["assistant", "user", "last-prompt", "custom-title"].contains(where: {
          head.hasPrefix("{\"type\":\"\($0)\"")
        })
      {
        continue
      }
      autoreleasepool { log.consume(Data(slice)) }
    }
    return log.story(partial: partial)
  }
  func load(
    codexDir: URL = codexHome, claudeDir: URL = claudeRoot, force: Bool = false, now: Date = Date()
  ) -> Library {
    let files = ["state_5.sqlite", "thread_history_1.sqlite"].flatMap { [$0, $0 + "-wal"] }
    let signature = files.map { name -> String in
      let url = codexDir.appendingPathComponent(name)
      let v = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
      return url.path + String(v?.contentModificationDate?.timeIntervalSince1970 ?? 0)
        + "/\(v?.fileSize ?? 0)"
    }
    if force || signature != stamp || now.timeIntervalSince(loaded) > 300 {
      do {
        codex = try Library.load(at: codexDir, now: now)
        stamp = signature
        loaded = now
      } catch {
        codex = Library()
        codex.notices.append(tr("未读取到 Codex 本机索引", "No local Codex index found"))
        stamp = []
      }
    }
    var lib = codex
    let root = claudeDir.appendingPathComponent("projects")
    let keys: [URLResourceKey] = [
      .isSymbolicLinkKey, .isDirectoryKey, .isRegularFileKey, .fileSizeKey,
      .contentModificationDateKey,
    ]
    func children(_ url: URL) -> [URL] {
      (try? fm.contentsOfDirectory(
        at: url, includingPropertiesForKeys: keys, options: .skipsHiddenFiles)) ?? []
    }
    var filesFound = [(URL, Date, Int)]()
    for project in children(root) {
      guard let v = try? project.resourceValues(forKeys: Set(keys)), v.isDirectory == true,
        v.isSymbolicLink == false
      else { continue }
      for file in children(project) where file.pathExtension == "jsonl" {
        guard let v = try? file.resourceValues(forKeys: Set(keys)), v.isRegularFile == true,
          v.isSymbolicLink == false, let modified = v.contentModificationDate,
          let bytes = v.fileSize,
          UUID(uuidString: file.deletingPathExtension().lastPathComponent) != nil
        else { continue }
        filesFound.append((file, modified, bytes))
      }
    }
    var current = [URL: Cached]()
    var used = Set<String>()
    for (url, modified, bytes) in filesFound.sorted(by: { $0.1 > $1.1 }).prefix(150) {
      if let c = cache[url], c.modified == modified && c.bytes == bytes && !force {
        current[url] = c
      } else {
        let s = autoreleasepool { transcript(url, size: bytes) }
        current[url] = Cached(modified: modified, bytes: bytes, story: s)
      }
      if let s = current[url]?.story, used.insert(s.id).inserted { lib.stories.append(s) }
    }
    cache = current
    if used.isEmpty {
      lib.notices.append(tr("未读取到 Claude Code 主会话", "No main Claude Code sessions found"))
    }
    if filesFound.count > 150 {
      lib.notices.append(
        tr("Claude Code 仅读取最近 150 份日志", "Only the latest 150 Claude Code logs are read"))
    }
    lib.stories.sort { $0.date > $1.date }
    return lib
  }
}
