import Foundation

func verifyResume(_ dir: URL) throws {
  let now = Date()
  let folder = dir.appendingPathComponent("小岛's $(echo wrong); $HOME & space")
  try fm.createDirectory(at: folder, withIntermediateDirectories: true)
  func sample(_ agent: Agent, _ cwd: String? = nil, _ id: String = UUID().uuidString) -> Story {
    Story(
      id: (agent == .claude ? "claude:" : "") + id, title: agent.rawValue,
      cwd: cwd ?? folder.path, date: agent == .claude ? now : now.addingTimeInterval(-1),
      archived: false, messages: [], files: [], agent: agent)
  }
  let claude = sample(.claude)
  let codex = sample(.codex)
  let nvm = dir.appendingPathComponent(".nvm/versions/node")
  for version in ["v9", "v22"] {
    let bin = nvm.appendingPathComponent(version + "/bin")
    try fm.createDirectory(at: bin, withIntermediateDirectories: true)
    for cli in ["claude", "codex"] {
      // A stand-in for the real CLI records exactly what Terminal would execute.
      let stub = """
        #!/bin/bash
        printf '%s\\n' "$PWD" "$0" "$#" "$1" "$2" > result

        """
      precondition(
        fm.createFile(
          atPath: bin.appendingPathComponent(cli).path,
          contents: Data(stub.utf8), attributes: [.posixPermissions: 0o700]))
    }
  }
  var links = [URL]()
  var scripts = [URL]()
  var accept = true
  var opener = SessionOpener(
    desktop: { url, done in
      links.append(url)
      done(accept)
    },
    executable: { $0.executable(user: dir, system: []) },
    terminal: { file, done in
      scripts.append(file)
      let p = Process()
      p.executableURL = file
      try! p.run()
      p.waitUntilExit()
      precondition(
        p.terminationStatus == 0 && !fm.fileExists(atPath: file.deletingLastPathComponent().path))
      done(true)
    })
  func check(_ s: Story, terminal: Bool = false, success: Bool = true) {
    var finished = 0
    opener.resume(s, inTerminal: terminal) { error in
      precondition((error == nil) == success)
      finished += 1
    }
    precondition(finished == 1)
  }
  func verifyArguments(_ s: Story) throws {
    let value = try String(contentsOf: folder.appendingPathComponent("result"), encoding: .utf8)
    let flag = s.agent == .claude ? "--resume" : "resume"
    let path = nvm.appendingPathComponent("v22/bin/" + s.agent.cli).path
    precondition(value == "\(folder.path)\n\(path)\n2\n\(flag)\n\(s.rawID)\n", value)
  }
  check(codex)
  precondition(links.map(\.absoluteString) == ["codex://threads/" + codex.rawID] && scripts.isEmpty)
  check(claude)
  try verifyArguments(claude)
  check(codex, terminal: true)
  try verifyArguments(codex)
  precondition(links.count == 1 && scripts.count == 2)
  accept = false
  check(codex)
  try verifyArguments(codex)
  precondition(links.count == 2 && scripts.count == 3)
  for agent in Agent.allCases {
    for id in ["", "not-an-id", codex.rawID + "; echo wrong", codex.rawID + "\0"] {
      let bad = sample(agent, nil, id)
      precondition(bad.resumeCommand == nil)
      check(bad, success: false)
    }
    for cwd in ["relative", "/tmp\nbad", dir.appendingPathComponent("missing").path] {
      check(sample(agent, cwd), terminal: true, success: false)
    }
  }
  precondition(links.count == 2 && scripts.count == 3)
  let m = Model()
  m.opener = opener
  m.refreshBoard(Library(stories: [claude, codex]), now: now)
  m.openCurrent()
  try verifyArguments(claude)
  m.query = codex.id
  m.openCurrent()
  try verifyArguments(codex)
  m.change(.all)
  m.step(1)
  m.query = ""  // The field editor can commit the same value again on Return.
  precondition(m.pending == nil && m.selected == codex.id)
  m.openCurrent()
  try verifyArguments(codex)
  m.query = "missing"
  m.openCurrent()
  precondition(links.count == 4 && scripts.count == 6)
  opener.terminal = { file, done in
    scripts.append(file)
    done(false)
  }
  check(claude, success: false)
  precondition(!fm.fileExists(atPath: scripts.last!.deletingLastPathComponent().path))
  opener.executable = { _ in nil }
  check(claude, success: false)
  precondition(scripts.count == 7)
  print(
    "PASS original session IDs, selection, desktop fallback, terminal argv, quoting, cleanup and failures"
  )
}
