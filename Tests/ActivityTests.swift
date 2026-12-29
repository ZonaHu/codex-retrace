import Foundation
import SQLite3

func verifyActivities(_ root: URL) throws {
  let now = Date(timeIntervalSince1970: 1_760_000_000)
  let iso = ISO8601DateFormatter()
  let directory = "/example/dog's project"
  let file = directory + "/src/Map.swift"
  let project = root.appendingPathComponent("projects/fake")
  try fm.createDirectory(at: project, withIntermediateDirectories: true)
  let claudeID = UUID().uuidString.lowercased()
  let codexID = UUID().uuidString.lowercased()
  let log = project.appendingPathComponent(claudeID + ".jsonl")
  func item(_ type: String, _ delta: Double, _ content: Any, stop: String = "") throws -> Data {
    let message: [String: Any] = ["content": content, "stop_reason": stop]
    let record: [String: Any] = [
      "uuid": UUID().uuidString, "type": type, "sessionId": claudeID,
      "cwd": directory, "gitBranch": "main", "message": message,
      "timestamp": iso.string(from: now.addingTimeInterval(delta)),
    ]
    var entry = record
    if type == "user" && delta == -53 {
      entry["toolUseResult"] = [
        "structuredPatch": [
          [
            "oldStart": 5, "newStart": 5, "oldLines": 1, "newLines": 1,
            "lines": ["-intermediate", "+new"],
          ]
        ]
      ]
    }
    return try JSONSerialization.data(withJSONObject: entry) + Data([10])
  }
  func operation(_ key: String, _ name: String, _ input: [String: Any]) -> [[String: Any]] {
    [["type": "tool_use", "name": name, "id": key, "input": input]]
  }
  func result(_ key: String, fail: Bool = false) -> [[String: Any]] {
    [
      [
        "type": "tool_result", "tool_use_id": key, "is_error": fail,
        "content": "private tool output",
      ]
    ]
  }
  var text = Data("{bad json}\n".utf8)
  text += try item("user", -55, "修复离线地图")
  text += try item("assistant", -54, operation("e", "Edit", ["file_path": file]))
  text += try item("user", -53, result("e"))
  text += try item("assistant", -52, operation("w", "Write", ["file_path": "bad.txt"]))
  text += try item("user", -51, result("w", fail: true))
  text += try item(
    "assistant", -50,
    [["type": "thinking", "thinking": "hidden"], ["type": "text", "text": "Cache repaired"]],
    stop: "end_turn")
  try text.write(to: log)
  try fm.createSymbolicLink(
    at: project.appendingPathComponent(UUID().uuidString + ".jsonl"), withDestinationURL: log)
  let reader = AgentReader()
  let onlyClaude = reader.load(codexDir: project, claudeDir: root, now: now)
  precondition(onlyClaude.stories.count == 1)
  let c = onlyClaude.stories[0]
  precondition(c.agent == .claude && c.rawID == claudeID && c.activity.events.count == 1)
  precondition(
    c.resumeCommand == "cd -- '/example/dog'\\''s project' && claude --resume " + claudeID)
  precondition(
    c.body.contains("cache repaired") && !c.body.contains("private") && !c.body.contains("hidden"))
  precondition(Hit(c, ["map.swift"]) != nil && Hit(c, ["claude"]) != nil)

  let dbURL = root.appendingPathComponent("thread_history_1.sqlite")
  var handle: OpaquePointer?
  precondition(sqlite3_open(dbURL.path, &handle) == SQLITE_OK)
  let safe = directory.replacingOccurrences(of: "'", with: "''")
  let sql = """
    CREATE TABLE thread_items(thread_id,item_id,item_type,item_json,rollout_ordinal,created_at_ms,completed_at_ms);
    INSERT INTO thread_items VALUES
      ('\(codexID)','one','fileChange','{"status":"completed","changes":[{"path":"\(safe)/src/Map.swift"}]}',1,1759999800000,NULL),
      ('\(codexID)','two','commandExecution','{"status":"completed","cwd":"\(safe)","command":"/bin/zsh -lc ''swift test''","exitCode":0}',2,1759999810000,1759999820000),
      ('\(codexID)','three','fileChange','{"status":"failed","changes":[{"path":"/bad.txt"}]}',3,1759999830000,NULL);
    """
  precondition(sqlite3_exec(handle, sql, nil, nil, nil) == SQLITE_OK)
  sqlite3_close(handle)
  let activity = try Library.codexActivity(SQL(dbURL), codexID, since: now.addingTimeInterval(-500))
  precondition(activity.events.count == 2)
  func codex(_ cwd: String, _ changes: [Trace] = []) -> Story {
    var a = activity
    a.branch = "main"
    a.events += changes
    return Story(
      id: codexID, title: "Map", cwd: cwd, date: now.addingTimeInterval(-150), archived: false,
      messages: [], files: [], activity: a)
  }
  func desks(_ codex: Story, _ claude: Story) -> [Desk] {
    Desk.collect(Library(stories: [codex, claude]), now: now)
  }
  precondition(desks(codex("/other/dog's project"), c).count == 2)
  let desk = desks(codex(directory), c)[0]
  precondition(desk.timeline.count == 3 && desk.agents.count == 2)
  precondition(Set(desk.findings.map(\.reason)) == [.stale, .overlap])
  let model = Model()
  model.refreshBoard(Library(stories: [codex(directory), c]), now: now)
  model.boardFilter = .new
  model.visits = ["all": now.addingTimeInterval(-100).timeIntervalSince1970]
  precondition(model.filteredDesks.count == 1)
  model.visits = [privateKey(desk.id): desk.date.timeIntervalSince1970]
  precondition(model.filteredDesks.isEmpty)
  model.boardFilter = .review
  model.seen = Set(desk.findings.map(\.id))
  precondition(model.filteredDesks.isEmpty)
  model.seen = []
  precondition(model.filteredDesks.count == 1)
  let note = desk.brief(to: .codex, seen: [], selection: [c.id])
  precondition(
    note.contains(Interface.english ? "Edit after test" : "测试后有改动")
      && note.contains("Cache repaired")
      && !note.contains("private tool output"))
  let retry = Check("swift test", cwd: directory)!
  let later = Trace(id: "retry", date: now, kind: .test(retry, true))
  precondition(desks(codex(directory, [later]), c)[0].findings.map(\.reason) == [.overlap])
  let failed = Trace(id: "fail", date: now, kind: .test(retry, false))
  precondition(
    Set(desks(codex(directory, [failed]), c)[0].findings.map(\.reason)) == [.overlap, .failure])
  precondition(
    Check("npm test | tail", cwd: directory) == nil
      && Check("echo swift test", cwd: directory) == nil)
  precondition(Check("cd src && npm test", cwd: directory)?.directory == directory + "/src")
  precondition(
    Check("CI=1 /tmp/python3 -m pytest -q", cwd: directory)?.runner == "python3 -m pytest")
  precondition(Phase.infer("inProgress", date: now.addingTimeInterval(-200), now: now) == .quiet)
  text += try item("user", -30, "选一下")
  text += try item("assistant", -26, operation("q", "AskUserQuestion", [:]))
  try text.write(to: log)
  let pending = reader.load(codexDir: project, claudeDir: root, now: now).stories[0]
  precondition(pending.activity.status == "question")
  text += try item("user", -20, result("q"))
  text += try item("assistant", -19, operation("t", "Bash", ["command": "swift test"]))
  text += try item("user", -10, result("t"))
  try text.write(to: log)
  let done = reader.load(codexDir: project, claudeDir: root, now: now).stories[0]
  precondition(
    done.activity.status != "question"
      && desks(codex(directory), done)[0].findings.map(\.reason) == [.overlap])
  // Check both real wire formats together, including an optional start column.
  var connection: OpaquePointer?
  precondition(sqlite3_open(dbURL.path, &connection) == SQLITE_OK)
  let update = """
    ALTER TABLE thread_items ADD COLUMN started_at_ms;
    UPDATE thread_items SET started_at_ms=1759999940000,completed_at_ms=1759999950000 WHERE item_id='two';
    UPDATE thread_items SET item_json=json_set(item_json,'$.changes[0].diff',
      '@@ -5 +5 @@'||char(10)||'-old'||char(10)||'+intermediate') WHERE item_id='one';
    """
  precondition(sqlite3_exec(connection, update, nil, nil, nil) == SQLITE_OK)
  sqlite3_close(connection)
  let updated = try Library.codexActivity(SQL(dbURL), codexID, since: now.addingTimeInterval(-500))
  let beforeTest = Story(
    id: codexID, title: "Map", cwd: directory, date: now, archived: false, messages: [], files: [],
    activity: Activity(branch: "main", events: updated.events))
  let integrated = desks(beforeTest, c)[0]
  precondition(integrated.files.first?.finding?.reason == .intersect)
  precondition(integrated.tests.first?.state == .during)
  precondition(!integrated.report(seen: []).contains("intermediate"))
  let bytes = try Data(contentsOf: log)
  precondition(bytes == text)
  print(
    "PASS paired Claude tools, read-only log refresh, resume quoting, cross-agent evidence, workspace isolation, handoff, retry and pending question"
  )
}
