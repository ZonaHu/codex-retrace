import Foundation

struct TestRun: Identifiable {
  enum State: String {
    case failed = "执行失败"
    case during = "执行中有写入"
    case stale = "需要复测"
    case current = "未见后续写入"
    var label: String {
      if !Interface.english { return rawValue }
      switch self {
      case .failed: return "Failed"
      case .during: return "Edit during test"
      case .stale: return "Rerun needed"
      case .current: return "No later edits"
      }
    }
  }
  let row: Record, check: Check, state: State, affected: [Record], runs: [Record]
  var id: String { row.id }
  var variant = 0
  var name: String { check.runner + (variant > 0 ? " · #\(variant)" : "") }
  func request(_ desk: Desk) -> String {
    var parts = [
      tr(
        "请复核当前分支与工作区差异。最近一次 \(check.runner)（\(stamp(row.trace.date))）记录为「\(state.label)」。",
        "Check the current branch and working tree diff. Last \(check.runner) run (\(stamp(row.trace.date))): \(state.label)."
      ),
      tr(
        "测试目录（相对项目）：\(desk.relative(check.directory))。以下文件名只作线索：",
        "Test folder relative to the project: \(desk.relative(check.directory)). Use the following filenames as hints only:"
      ),
    ]
    parts += affected.prefix(20).map { "- " + desk.relative($0.trace.path) }
    parts.append(
      tr(
        "先确认项目的测试方式及原始参数，在当前版本重新验证。不要修改代码。如无法确认参数，请先问我。返回执行范围、退出状态与失败原因。",
        "Confirm the test procedure and original arguments, then rerun on the current revision without changing code. If the arguments are unclear, ask first. Report scope, exit status and any failure cause."
      ))
    return parts.joined(separator: "\n")
  }
  var finding: Finding? {
    let reason: Finding.Reason
    let note: String
    switch state {
    case .current: return nil
    case .failed:
      reason = .failure
      note = tr(
        "这组命令最近一次执行失败。请查看退出原因，再复测。", "The latest run failed. Check the cause before rerunning.")
    case .during:
      reason = .during
      note = tr(
        "从启动到结束期间出现了写入，退出成功也可能只测到部分改动。请重跑同一命令。",
        "Files changed while the command ran. A passing run may have missed some changes. Rerun the same command."
      )
    case .stale:
      reason = .stale
      note = tr(
        "退出成功后，测试目录内还有 \(affected.count) 个文件被改动。请核对后复测。",
        "Files changed in the test folder after a successful run: \(affected.count). Review them and rerun."
      )
    }
    let evidence = ([row] + affected).sorted { a, b in
      a.trace.date == b.trace.date ? a.id < b.id : a.trace.date < b.trace.date
    }
    return Finding(reason: reason, title: name, note: note, source: row.story, records: evidence)
  }
  static func analyze(_ rows: [Record], writes: [Record]) -> (runs: [TestRun], unchecked: [Record])
  {
    var history = [[String]: [Record]]()
    for row in rows {
      if case .test(let check, _) = row.trace.kind {
        history[[check.directory, check.signature, row.branch], default: []].append(row)
      }
    }
    var results = [TestRun]()
    var untested = Dictionary(grouping: writes, by: { [$0.trace.path, $0.branch] })
      .compactMapValues(\.first)
    for group in history.values {
      guard let row = group.first, case .test(let check, let passed) = row.trace.kind else {
        continue
      }
      let start = row.trace.began ?? row.trace.date
      let prefix = check.directory == "/" ? "/" : check.directory + "/"
      var paths = Set<String>()
      var changed = [Record]()
      for write in writes {
        let path = write.trace.path
        guard path.hasPrefix(prefix), row.branch == write.branch else { continue }
        untested.removeValue(forKey: [path, write.branch])
        if passed && write.trace.date >= start && paths.insert(path).inserted {
          changed.append(write)
        }
      }
      let state: State =
        !passed
        ? .failed
        : changed.isEmpty
          ? .current : (changed.contains { $0.trace.date > row.trace.date } ? .stale : .during)
      results.append(TestRun(row: row, check: check, state: state, affected: changed, runs: group))
    }
    func newer(_ a: Record, _ b: Record) -> Bool {
      a.trace.date == b.trace.date ? a.id < b.id : a.trace.date > b.trace.date
    }
    results.sort { newer($0.row, $1.row) }
    let counts = Dictionary(grouping: results, by: { $0.check.runner })
    var next = [String: Int]()
    for i in results.indices {
      let name = results[i].check.runner
      if (counts[name]?.count ?? 0) > 1 {
        next[name, default: 0] += 1
        results[i].variant = next[name]!
      }
    }
    return (results, untested.values.sorted(by: newer))
  }
}

struct ReturnItem: Identifiable {
  let desk: Desk, summary: CatchUp
  var id: String { desk.id }
  var rank: Int {
    if summary.blocked > 0 { return 0 }
    return (summary.attention.first?.reason.priority ?? 4) + 1
  }
}

struct CatchUp {
  let since: Date
  let stories: [Story], events: [Record], attention: [Finding]
  var files: Int {
    Set(
      events.compactMap {
        if case .write(let p) = $0.trace.kind { return p }
        return nil
      }
    ).count
  }
  var runs: Int {
    events.filter {
      if case .test = $0.trace.kind { return true }
      return false
    }.count
  }
  var replied: Int { stories.filter { $0.activity.status == "completed" }.count }
  var blocked: Int {
    stories.filter { ["question", "failed", "interrupted"].contains($0.activity.status) }.count
  }
  var title: String {
    tr(
      "\(stories.count) 个会话更新 · \(files) 个文件 · \(runs) 次测试",
      "Sessions: \(stories.count) · Files: \(files) · Tests: \(runs)")
  }
  init(_ desk: Desk, since: Date, seen: Set<String>) {
    self.since = since
    let changes = desk.timeline.filter { $0.trace.date > since }
    events = changes
    let ids = Set(changes.map { $0.story.id })
    stories = desk.stories.filter { $0.date > since || ids.contains($0.id) }
    attention = desk.pending(seen).filter { $0.date > since }
  }
}

extension Desk {
  // PR text deliberately excludes questions, answers, absolute paths, branch names,
  // credentials in runner arguments and session identifiers. Never sent by Retrace.
  func relative(_ path: String) -> String {
    let base = id == "/" ? "/" : id + "/"
    if path == id { return "." }
    guard path.hasPrefix(base) else { return tr("目录外文件", "Outside workspace") }
    return String(path.dropFirst(base.count)).replace(#"[^\p{L}\p{N}._/+ -]"#, "_").cut(180)
  }
  func report(seen: Set<String>) -> String {
    var lines = [
      tr("### 回线 · 提交前核对（近 7 天）", "### Retrace · Pre-commit review (last seven days)"),
      tr(
        "仅基于本机可见操作。勾选代表人工核对，不代表验证通过。",
        "Based on visible local activity. Checkboxes record manual review only."),
    ]
    if stories.contains(where: { $0.activity.partial }) {
      lines.append(tr("部分会话的记录不完整。", "Some session records are incomplete."))
    }
    if findings.isEmpty {
      lines.append(tr("未检出提醒，仍需检查当前差异和测试。", "No alerts found. Check the current diff and tests."))
    }
    for item in findings {
      var text = "- [\(seen.contains(item.id) ? "x" : " ")] \(item.reason.label)"
      if item.records.isEmpty {
        text += " · \(item.source.agent.rawValue) · \(stamp(item.source.date))"
      }
      lines.append(text)
      for r in item.records {
        let what: String
        switch r.trace.kind {
        case .write:
          what =
            tr("修改 `\(relative(r.trace.path))` ", "Edited `\(relative(r.trace.path))` ")
            + (r.trace.patch?.label ?? "")
        case .test(let check, let ok):
          what =
            "`\(check.runner)` · \(ok ? tr("退出成功", "Passed") : tr("执行失败", "Failed")) · `\(relative(r.trace.path))`"
        }
        lines.append("  - \(r.source) · \(what)")
      }
    }
    if !tests.isEmpty { lines.append(tr("\n**最近测试**", "\n**Latest tests**")) }
    for test in tests {
      lines.append(
        "- \(test.row.source) · `\(test.name)` · `\(relative(test.check.directory))` · \(test.state.label)"
      )
    }
    if !unchecked.isEmpty {
      lines.append(
        tr("\n**未见同分支、相应目录的测试命令**", "\n**No matching test recorded for this branch and folder**"))
      for write in unchecked { lines.append("- [ ] `\(relative(write.trace.path))`") }
    }
    lines.append(
      tr(
        "\n请对照当前 diff 和 CI 核实，命令参数已省略。",
        "\nCheck the current diff and CI. Command arguments are omitted."))
    return lines.joined(separator: "\n")
  }
}
