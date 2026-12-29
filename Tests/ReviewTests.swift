import Foundation

func verifyReview() throws {
  precondition(Interface.usesEnglish("en-GB") && Interface.usesEnglish("fr-FR"))
  precondition(!Interface.usesEnglish("zh-Hans-CN") && !Interface.usesEnglish("zh-TW"))
  precondition(Interface.english == (CommandLine.arguments.last == "en"))
  precondition(Scope.board.label == (Interface.english ? "Board" : "协作台"))
  precondition(Finding.Reason.stale.rawValue == "测试后有改动")
  let root = "/demo"
  let path = root + "/map.swift"
  let base = Date(timeIntervalSince1970: 1_700_000_000)
  func t(_ n: Int) -> Date { base.addingTimeInterval(TimeInterval(n)) }
  func write(_ n: Int, _ diff: String = "", _ p: String? = nil) -> Trace {
    Trace(id: "w\(n)", date: t(n), kind: .write(p ?? path), patch: Patch.unified(diff))
  }
  func run(_ n: Int, _ start: Int, _ command: String = "swift test", _ ok: Bool = true) -> Trace {
    Trace(id: "t\(n)", date: t(n), kind: .test(Check(command, cwd: root)!, ok), began: t(start))
  }
  func desk(_ a: [Trace], _ b: [Trace], branch: String = "main", status: String = "completed")
    -> Desk
  {
    func story(
      _ name: String, _ agent: Agent, _ events: [Trace], _ branch: String, _ status: String
    ) -> Story {
      Story(
        id: name, title: "private TITLE", cwd: root, date: events.map(\.date).max() ?? base,
        archived: false,
        messages: [], files: [], agent: agent,
        activity: Activity(status: status, branch: branch, events: events))
    }
    return Desk.collect(
      Library(stories: [
        story("privateID", .codex, a, "main", "completed"),
        story("privateOther", .claude, b, branch, status),
      ]), now: t(100))[0]
  }
  let a = write(1, "@@ -9,3 +9,3 @@\n context\n-A\n+B\n tail")
  let b = write(4, "@@ -10 +10 @@\n-B\n+C")
  let undo = write(4, "@@ -10 +10 @@\n-B\n+A")
  let adjacent = write(2, "@@ -11 +11 @@\n-tail\n+new")
  precondition(a.patch?.label == "L10")
  precondition(Patch.unified("@@ -1,99 +1 @@\n-a\n+b") == nil)
  precondition(Patch.unified("@@ - + @@\n-x\n+y") == nil)
  precondition(desk([a], [adjacent]).findings.isEmpty)
  precondition(desk([a], [b]).findings.first?.reason == .intersect)
  precondition(desk([a], [undo]).findings.first?.reason == .reverted)
  precondition(desk([a], [undo], branch: "feature").findings.first?.reason == .overlap)
  let insert = write(2, "@@ -2,0 +3,2 @@\n+x\n+y")
  let shifted = write(5, "@@ -12 +12 @@\n-B\n+A")
  precondition(desk([a, insert], [shifted]).findings.first?.reason == .reverted)
  precondition(desk([a, insert], [b]).findings.isEmpty)
  precondition(desk([a, write(3)], [shifted]).findings.first?.reason == .overlap)
  let race = desk([a, run(5, 2)], [b])
  precondition(race.tests.first?.state == .during && race.findings.count == 2)
  let fail = desk([a, run(3, 2), run(6, 5, "swift test", false)], [b])
  precondition(fail.tests.first?.state == .failed)
  let retested = desk([a, run(3, 2), run(8, 6)], [b])
  precondition(retested.tests.first?.state == .current && retested.tests.first?.runs.count == 2)
  precondition(retested.findings.count == 1)
  let checklist = retested.report(seen: [])
  precondition(checklist.contains(Interface.english ? "Line overlap" : "行段重叠"))
  precondition(checklist.contains(Interface.english ? "No later edits" : "未见后续写入"))
  precondition(
    retested.tests[0].request(retested).contains(
      Interface.english ? "Check the current branch" : "请复核当前分支"))
  let secret = "SECRET=yes swift test"
  let changed = desk(
    [a, run(3, 2), run(8, 6, secret)], [b, write(5, "", root + "/other.swift")], status: "question")
  precondition(changed.tests.count == 2 && changed.tests.last?.affected.count == 2)
  let prompt = CatchUp(changed, since: t(3), seen: [])
  precondition(prompt.runs == 1 && prompt.files == 2 && prompt.blocked == 1 && prompt.replied == 1)
  precondition(CatchUp(changed, since: t(8), seen: []).stories.isEmpty)
  let report = changed.report(seen: Set(changed.findings.map(\.id)))
  precondition(
    report.contains("[x]") && report.contains("L10") && !report.contains("private")
      && !report.contains("SECRET") && !report.contains(root))
  let other = desk([run(3, 2)], [b], branch: "dev")
  precondition(other.unchecked.count == 1 && other.tests[0].state == .current)
  let sub = desk([run(3, 2, "cd src && swift test")], [write(4, "", root + "/src2/a")])
  precondition(sub.unchecked.count == 1)
  print(
    "PASS patch replay, shifted lines, reverts, disjoint hunks, test races, branch isolation, retests, catch-up and PR redaction"
  )
}

func verifyDisk(_ tmp: URL) throws {
  let root = tmp.resolvingSymlinksInPath().appendingPathComponent("source")
  try fm.createDirectory(at: root, withIntermediateDirectories: true)
  let file = root.appendingPathComponent("file.swift")
  let other = root.appendingPathComponent("gone.ts")
  let time = Date().addingTimeInterval(-90)
  try Data("alpha".utf8).write(to: file)
  try Data().write(to: other)
  try Data("ignored".utf8).write(to: root.appendingPathComponent(".secret.json"))
  try Data("unknown".utf8).write(to: root.appendingPathComponent("a.pem"))
  try fm.createSymbolicLink(at: root.appendingPathComponent("link.swift"), withDestinationURL: file)
  let dir = root.appendingPathComponent("node_modules")
  try fm.createDirectory(at: dir, withIntermediateDirectories: true)
  try Data().write(to: dir.appendingPathComponent("ignored.ts"))
  precondition(!SourceSnapshot.allowed(tmp, in: root.path))
  let initial = try SourceSnapshot.scan(root, desk: root.path)
  precondition(initial.entries.count == 2 && !initial.partial)
  guard let old = initial.entries[file.path]?.date else { throw CocoaError(.fileReadUnknown) }
  try Data("bravo".utf8).write(to: file)
  try fm.setAttributes([.modificationDate: old], ofItemAtPath: file.path)
  try fm.removeItem(at: other)
  try Data("new".utf8).write(to: root.appendingPathComponent("feature.py"))
  let scan = try SourceSnapshot.scan(root, desk: root.path)
  let review = DiskReview(scan, previous: DiskReview(initial))
  precondition(
    review.changes.count == 3
      && review.changes.contains(
        Interface.english ? "Content changed · file.swift" : "内容改变 · file.swift")
  )
  precondition(review.touched(after: time, within: root.path).count == 2)
  let run = Trace(id: "t", date: time, kind: .test(Check("swift test", cwd: root.path)!, true))
  let story = Story(
    id: "f", title: "test", cwd: root.path, date: time, archived: false, messages: [], files: [],
    activity: Activity(events: [run]))
  let desk = Desk.collect(Library(stories: [story]), now: Date())[0]
  precondition(review.comparisons(desk).first?.1.count == 2)
  let text = review.summary(desk)
  precondition(text.contains("file.swift") && !text.contains(root.path) && !text.contains("bravo"))
  let model = Model()
  model.visits = [:]
  model.departure = time.addingTimeInterval(-10).timeIntervalSince1970
  model.refreshBoard(Library(stories: [story]), now: Date())
  model.boardFilter = .new
  precondition(model.filteredDesks.count == 1 && model.returns.first?.summary.runs == 1)
  model.visits = [privateKey(desk.id): time.timeIntervalSince1970]
  precondition(model.filteredDesks.isEmpty && model.returns.isEmpty)
  print(
    "PASS optional scan, file time, additions/removals, same-size changes, exclusions and checkpoint precedence"
  )
}
