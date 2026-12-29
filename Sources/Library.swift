import Foundation
import SQLite3

let fm = FileManager.default
let home = fm.homeDirectoryForCurrentUser
let codexHome: URL = {
  if let custom = ProcessInfo.processInfo.environment["CODEX_HOME"], custom.hasPrefix("/") {
    return URL(fileURLWithPath: custom, isDirectory: true)
  }
  return home.appendingPathComponent(".codex")
}()
extension String {
  var trim: String { trimmingCharacters(in: .whitespacesAndNewlines) }
  func cut(_ n: Int) -> String {
    let s = prefix(n)
    return String(s) + (s.endIndex == endIndex ? "" : "…")
  }
  func replace(_ regex: String, _ sub: String = "") -> String {
    replacingOccurrences(of: regex, with: sub, options: .regularExpression)
  }
  var plain: String {
    replace(#"\[([^\]\n]+)\]\([^\n]*?\)"#, "$1").replace(#"(?m)^\s*#{1,6} |\*\*|`|^::[^\n]*"#).trim
  }
  var line: String { cut(460).plain.replace(#"\s+"#, " ") }
  var key: String { precomposedStringWithCanonicalMapping.lowercased() }
  func has(_ part: String) -> Bool { range(of: part, options: .literal) != nil }
  func match(_ terms: [String]) -> Bool { terms.allSatisfy { has($0) } }
  var neat: String {
    if contains("<send_user_message_question_reply>") {
      let body = replace(
        #"(?s)^.*?<send_user_message_question_reply>|</send_user_message_question_reply>.*$"#)
      if let a = try? JSONSerialization.jsonObject(with: Data(body.utf8)) as? [[String: Any]] {
        let s = a.flatMap { obj -> [String] in
          if let answer = obj["answer"] as? String { return [answer] }
          if let answers = obj["answers"] as? [String] { return answers }
          if let answers = obj["answers"] as? [String: Any] {
            return answers.values.compactMap { $0 as? [String: Any] }.flatMap {
              $0["answers"] as? [String] ?? []
            }
          }
          return []
        }.joined(separator: " · ")
        return s.isEmpty ? tr("补充了选择", "Selection updated") : s
      }
    }
    if hasPrefix("<turn_aborted>") { return tr("已中断", "Interrupted") }
    return trim
  }
}
final class SQL {
  var handle: OpaquePointer?
  init(_ file: URL) throws {
    guard
      sqlite3_open_v2(file.path, &handle, SQLITE_OPEN_READONLY | SQLITE_OPEN_NOMUTEX, nil)
        == SQLITE_OK
    else {
      sqlite3_close(handle)
      handle = nil
      throw NSError(domain: "Library", code: 1)
    }
    sqlite3_busy_timeout(handle, 1200)
  }
  deinit { sqlite3_close(handle) }
  func read(_ sql: String, arg: String? = nil, visit: ((Int32) -> String) -> Void) throws {
    var stmt: OpaquePointer?
    guard sqlite3_prepare_v2(handle, sql, -1, &stmt, nil) == SQLITE_OK else {
      throw NSError(domain: "Schema", code: 2)
    }
    defer { sqlite3_finalize(stmt) }
    if let arg {
      sqlite3_bind_text(stmt, 1, arg, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
    }
    while true {
      let rc = sqlite3_step(stmt)
      if rc == SQLITE_DONE { break }
      guard rc == SQLITE_ROW else { throw NSError(domain: "Busy", code: 3) }
      visit { n in sqlite3_column_text(stmt, n).map { String(cString: $0) } ?? "" }
    }
  }
}
struct Exchange: Identifiable {
  let id: String, date: Date, ask: String, answer: String, status: String
  var corpus: String
  init(_ id: String, _ date: Date, _ ask: String, _ answer: String, _ status: String = "completed")
  {
    self.id = id
    self.date = date
    self.ask = ask
    self.answer = answer
    self.status = status
    corpus = (ask + "\n" + answer).key
  }
  var fallback: String {
    switch status {
    case "inProgress": return tr("这轮还没有最终回复", "No final reply yet")
    case "interrupted": return tr("这轮已中断", "This turn was interrupted")
    case "failed": return tr("这轮未能完成", "This turn failed")
    default: return tr("本机没有这轮的最终回复", "No final reply stored on this Mac")
    }
  }
}
struct Product: Identifiable {
  let url: URL, date: Date, bytes: Int, directory: Bool
  var id: String { url.path }
  var name: String { url.lastPathComponent }
  var ext: String { url.pathExtension.lowercased() }
  var kind: String {
    switch ext {
    case "app": return tr("应用", "Apps")
    case "mp4", "mov", "m4v", "mp3", "wav", "m4a", "webm": return tr("影音", "Media")
    case "png", "heic", "jpg", "jpeg", "gif", "webp", "svg": return tr("图片", "Images")
    case "md", "txt", "docx", "pdf", "xlsx", "csv", "pages", "pptx", "srt": return tr("文档", "Docs")
    default: return directory ? tr("文件夹", "Folders") : tr("其他", "Other")
    }
  }
  var size: String {
    directory ? kind : ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
  }
}
struct Story: Identifiable {
  let agent: Agent, activity: Activity
  var rawID: String { agent == .claude ? String(id.dropFirst(7)) : id }
  var resumeLabel: String {
    agent == .claude ? tr("复制续接命令", "Copy resume command") : tr("在 Codex 打开", "Open in Codex")
  }
  var resumeCommand: String? {
    guard agent == .claude, UUID(uuidString: rawID) != nil, cwd.hasPrefix("/"),
      cwd.rangeOfCharacter(from: .controlCharacters) == nil
    else { return nil }
    let quoted = cwd.replacingOccurrences(of: "'", with: "'\\''")
    return "cd -- '\(quoted)' && claude --resume " + rawID
  }

  let id: String, title: String, cwd: String, date: Date, archived: Bool, messages: [Exchange],
    files: [Product]
  let standalone: Bool
  let project: String, blurb: String, meta: String, body: String, fileIndex: String,
    phonetic: String
  init(
    id: String, title: String, cwd: String, date: Date, archived: Bool, messages: [Exchange],
    files: [Product], agent: Agent = .codex, activity: Activity = Activity()
  ) {
    self.id = id
    self.agent = agent
    self.activity = activity
    self.title = title
    self.cwd = cwd
    self.date = date
    self.archived = archived
    self.messages = messages
    self.files = files
    let component = URL(fileURLWithPath: cwd).lastPathComponent
    standalone = cwd.hasPrefix(home.path + "/Documents/Codex/")
    project =
      standalone
      ? tr("独立会话", "Standalone") : (component.isEmpty ? tr("本机", "Local") : component)
    blurb =
      messages.first(where: { !$0.answer.isEmpty })?.answer.line ?? messages.first?.ask.line ?? ""
    meta =
      ([title, project, id, cwd, agent.rawValue, activity.branch] + activity.events.map(\.path))
      .joined(separator: "\n").key
    body = messages.map(\.corpus).joined(separator: "\n")
    fileIndex = files.map(\.name).joined(separator: "\n").key
    let latin =
      title.applyingTransform(.toLatin, reverse: false)?.folding(
        options: .diacriticInsensitive, locale: nil
      ).lowercased() ?? ""
    phonetic =
      latin.replace("[^a-z0-9]") + " "
      + latin.components(separatedBy: " ").compactMap { $0.first.map(String.init) }.joined()
  }
  var link: String { agent == .claude ? "Claude Code · " + rawID : "codex://threads/" + id }
  var colorKey: Int { project.utf8.reduce(0) { ($0 + Int($1)) % 5 } }
  var folder: URL { URL(fileURLWithPath: cwd) }
  func related(in library: [Story]) -> [(Story, String)] {
    library.compactMap { other -> (Story, String)? in
      if other.id == id { return nil }
      if other.body.has(rawID) || body.has(other.rawID) || other.cwd.has(rawID)
        || cwd.has(other.rawID)
      {
        return (other, tr("引用会话 ID", "References session ID"))
      }
      if cwd == other.cwd { return (other, tr("同一工作目录", "Same working folder")) }
      if standalone, other.standalone,
        body.has(other.cwd.key) || other.body.has(cwd.key)
      {
        return (other, tr("提到工作目录", "Mentions working folder"))
      }
      return nil
    }.sorted { a, b in
      (a.1 == tr("同一工作目录", "Same working folder") ? 1 : 0)
        < (b.1 == tr("同一工作目录", "Same working folder") ? 1 : 0)
    }
  }
}
struct Hit: Identifiable {
  let story: Story, score: Int, snippet: String, file: String?, exchange: String?
  var id: String { story.id }
  init?(_ s: Story, _ terms: [String]) {
    story = s
    guard !terms.isEmpty else {
      score = 0
      snippet = s.blurb
      file = nil
      exchange = nil
      return
    }
    let title = s.title.key
    guard
      terms.allSatisfy({ t in
        s.meta.has(t) || s.fileIndex.has(t) || s.phonetic.has(t) || s.body.has(t)
      })
    else { return nil }
    let fileTerms = terms.filter { s.fileIndex.has($0) }
    let filename = terms.joined(separator: " ")
    let exact =
      s.files.first { $0.name.key == filename }
      ?? s.files.first { $0.url.deletingPathExtension().lastPathComponent.key == filename }
    let f = exact ?? (fileTerms.isEmpty ? nil : s.files.first { $0.name.key.match(fileTerms) })
    let passage = terms.filter { !s.meta.has($0) && !s.fileIndex.has($0) }
    let needle = passage.isEmpty ? terms : passage
    let m =
      s.messages.first { $0.corpus.match(needle) }
      ?? s.messages.first { e in needle.contains { e.corpus.has($0) } }
    exchange = m?.id
    file = f?.name
    if let f {
      snippet = f.name
    } else if let m, let term = needle.first(where: { m.corpus.has($0) }) {
      let text = m.ask.key.has(term) ? m.ask : m.answer
      if let range = text.range(of: term, options: .caseInsensitive) {
        let start =
          text.index(range.lowerBound, offsetBy: -14, limitedBy: text.startIndex) ?? text.startIndex
        snippet = (start == text.startIndex ? "" : "…") + String(text[start...].prefix(170)).line
      } else {
        snippet = s.blurb
      }
    } else {
      snippet = s.blurb
    }
    score =
      s.id == terms.first || exact != nil
      ? 120
      : (title.match(terms)
        ? 95
        : (f != nil
          ? 85
          : (s.phonetic.match(terms)
            ? 75 : (s.meta.match(terms) ? 65 : (m?.corpus.match(terms) == true ? 50 : 20)))))
  }
}
struct Library {
  var stories = [Story]()
  var limited = false
  var notices = [String]()
  static func files(_ cwd: String) -> [Product] {
    guard cwd.hasPrefix("/") else { return [] }
    let root = URL(fileURLWithPath: cwd).appendingPathComponent("outputs").standardizedFileURL
    guard root.path.hasPrefix(home.path + "/Documents/Codex/"),
      root.resolvingSymlinksInPath().path == root.path
    else { return [] }
    let keys: Set<URLResourceKey> = [
      .contentModificationDateKey, .fileSizeKey, .isDirectoryKey, .isSymbolicLinkKey,
    ]
    guard
      let list = try? fm.contentsOfDirectory(
        at: root, includingPropertiesForKeys: Array(keys), options: .skipsHiddenFiles)
    else { return [] }
    return list.compactMap { url -> Product? in
      guard let v = try? url.resourceValues(forKeys: keys), v.isSymbolicLink != true else {
        return nil
      }
      return Product(
        url: url, date: v.contentModificationDate ?? .distantPast, bytes: v.fileSize ?? 0,
        directory: v.isDirectory ?? false)
    }.sorted { a, b in a.date == b.date ? a.name < b.name : a.date > b.date }
  }
  static func load(at dir: URL = codexHome, now: Date = Date()) throws -> Library {
    let db = try SQL(dir.appendingPathComponent("state_5.sqlite"))
    let hist = try? SQL(dir.appendingPathComponent("thread_history_1.sqlite"))
    var result = Library()
    var rows = [[String]]()
    result.limited = hist == nil
    // Older desktop indexes can lack name, preview or recency_at. Only
    // use known identifiers in SQL, even when the database is untrusted.
    var columns = Set<String>()
    try db.read("PRAGMA table_info(threads)") { columns.insert($0(1)) }
    guard Set(["id", "cwd", "updated_at", "source"]).isSubset(of: columns) else {
      throw NSError(domain: "Schema", code: 2)
    }
    let fields = [
      "id", "name", "cwd", "recency_at", "archived", "preview", "first_user_message", "title",
      "git_branch", "updated_at",
    ]
    let projection = fields.map { field -> String in
      if field == "recency_at" {
        return columns.contains(field) ? "coalesce(nullif(recency_at,0),updated_at)" : "updated_at"
      }
      if columns.contains(field) { return field }
      return field == "archived" ? "0" : "''"
    }.joined(separator: ", ")
    try db.read(
      """
      SELECT \(projection) FROM threads
      WHERE source IN ('vscode','cli','appServer') ORDER BY 4 DESC
      """
    ) { get in rows.append(fields.indices.map { get(Int32($0)) }) }
    for r in rows {
      let id = r[0]
      let cwd = r[2]
      let date = Date(timeIntervalSince1970: max(Double(r[3]) ?? 0, Double(r[9]) ?? 0))
      guard UUID(uuidString: id) != nil else { continue }
      var turns = [Exchange]()
      do {
        try hist?.read(
          """
          SELECT t.turn_id,t.started_at,t.status,json_extract(u.item_json,'$.content'),json_extract(a.item_json,'$.text')
          FROM thread_turns t
          LEFT JOIN thread_items u ON u.thread_id=t.thread_id AND u.turn_id=t.turn_id AND u.item_id=t.first_user_item_id AND u.item_type='userMessage'
          LEFT JOIN thread_items a ON a.thread_id=t.thread_id AND a.turn_id=t.turn_id AND a.item_id=t.final_agent_item_id AND a.item_type='agentMessage'
          WHERE t.thread_id=? ORDER BY t.rollout_ordinal DESC
          """, arg: id
        ) { get in
          let raw = get(3)
          let content =
            (try? JSONSerialization.jsonObject(with: Data(raw.utf8))) as? [[String: Any]]
          let ask = content?.compactMap { $0["text"] as? String }.joined(separator: "\n").neat ?? ""
          let answer = get(4).trim
          if !ask.isEmpty || !answer.isEmpty {
            turns.append(
              Exchange(
                get(0), Date(timeIntervalSince1970: Double(get(1)) ?? date.timeIntervalSince1970),
                ask, answer, get(2)))
          }
        }
      } catch { result.limited = true }
      let initial = (r[5].isEmpty ? r[6] : r[5]).neat
      if turns.isEmpty && !initial.isEmpty { turns = [Exchange(id, date, initial, "")] }
      let title = (r[1].trim.isEmpty ? (initial.isEmpty ? r[7].neat : initial) : r[1]).line.cut(110)
      var activity = Activity()
      if let hist, date >= now.addingTimeInterval(-604800), r[4] != "1" {
        do {
          activity = try codexActivity(hist, id, since: now.addingTimeInterval(-604800))
        } catch { activity.partial = true }
      }
      activity.status = turns.first?.id == id ? "" : turns.first?.status ?? ""
      activity.branch = r[8]
      result.stories.append(
        Story(
          id: id, title: title.isEmpty ? tr("未命名会话", "Untitled session") : title, cwd: cwd,
          date: date,
          archived: r[4] == "1", messages: turns, files: files(cwd), activity: activity))
    }
    return result
  }
}
