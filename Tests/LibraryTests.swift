import Foundation
import SQLite3

// Bypass the desktop entirely. The production reader must never create the DB.
private func create(_ url: URL, _ script: String) {
  var db: OpaquePointer?
  precondition(sqlite3_open(url.path, &db) == SQLITE_OK)
  defer { sqlite3_close(db) }
  precondition(sqlite3_exec(db, script, nil, nil, nil) == SQLITE_OK)
}

@main
struct LibraryTests {
  static func main() throws {
    let dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try fm.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: dir) }

    let fixture = dir.appendingPathComponent("agents")
    try verifyReview()
    try verifyDisk(dir)
    try verifyActivities(fixture)
    try verifyResume(dir)
    let index = dir.appendingPathComponent("state_5.sqlite")
    let history = dir.appendingPathComponent("thread_history_1.sqlite")
    let id = UUID().uuidString.lowercased()
    let archive = UUID().uuidString.lowercased()
    precondition((try? Library.load(at: dir)) == nil && !fm.fileExists(atPath: index.path))
    create(
      index,
      """
      CREATE TABLE threads(id, cwd, updated_at, source, title, archived);
      INSERT INTO threads VALUES
        ('\(id)', '/example/coast', 5, 'vscode', '海岸手记', 0),
        ('\(archive)', '/example/coast', 4, 'cli', 'Old issue', 1),
        ('bad', '/example', 7, 'cli', 'Invalid ID', 0),
        ('\(UUID().uuidString)', '/example', 9, 'subagent', 'Hidden', 0);
      """)
    let fallback = try Library.load(at: dir)
    precondition(fallback.limited && fallback.stories.map(\.id) == [id, archive])
    precondition(!fm.fileExists(atPath: history.path))

    create(
      history,
      """
      CREATE TABLE thread_turns(thread_id, turn_id, started_at, status, first_user_item_id,
                                final_agent_item_id, rollout_ordinal);
      CREATE TABLE thread_items(thread_id, turn_id, item_id, item_type, item_json);
      INSERT INTO thread_turns VALUES ('\(id)', 'a', 5, 'completed', 'q', 'r', 1);
      INSERT INTO thread_items VALUES
        ('\(id)', 'a', 'q', 'userMessage', '{"content":[{"text":"Where is the pier?"}]}'),
        ('\(id)', 'a', 't', 'commandExecution', '{"text":"excludedToolOutput"}'),
        ('\(id)', 'a', 'r', 'agentMessage', '{"text":"灯塔旁边"}');
      """)
    let before = try [index, history].map { try Data(contentsOf: $0) }
    let library = try Library.load(at: dir)
    precondition(!library.limited)
    let s = library.stories[0]
    precondition(s.messages.count == 1 && !s.body.contains("excludedtooloutput"))
    precondition(s.related(in: library.stories).count == 1)
    let m = Model()
    m.library = library
    m.change(.archived)
    precondition(m.hits.map(\.id) == [archive])
    m.change(.all)
    for query in ["haian", "PIER 灯塔", s.link, id] {
      m.query = query
      m.filter()
      precondition(m.hits.map(\.id) == [id], query)
    }
    let clip = Clip(thread: s, turn: s.messages[0], product: nil)
    precondition(handoff([clip], "Next").contains("灯塔旁边"))
    let after = try [index, history].map { try Data(contentsOf: $0) }
    precondition(before == after)
    print("PASS legacy schema, read-only access, tool exclusion, archive, search, links, handoff")

    let modern = dir.appendingPathComponent("modern")
    try fm.createDirectory(at: modern, withIntermediateDirectories: true)
    create(
      modern.appendingPathComponent(index.lastPathComponent),
      """
      CREATE TABLE threads(id,name,cwd,updated_at,recency_at,archived,preview,first_user_message,title,source);
      INSERT INTO threads VALUES
        ('\(id)','Lighthouse','/sample',1,10,0,'First question','','Long title','vscode'),
        ('\(archive)','Earlier','/sample',5,0,1,'','Earlier question','','cli');
      """)
    let current = try Library.load(at: modern)
    precondition(current.stories.map(\.title) == ["Lighthouse", "Earlier"])
    precondition(current.stories[1].messages.first?.ask == "Earlier question")
    func story(_ name: String, _ path: String) -> Story {
      let file = Product(
        url: URL(fileURLWithPath: path + "/Map 1.pdf"), date: Date(), bytes: 0, directory: false)
      return Story(
        id: name, title: "Map", cwd: path, date: Date(), archived: false, messages: [],
        files: [file])
    }
    m.library = Library(stories: [story(id, "/example/a"), story(archive, "/example/b")])
    m.locate(URL(fileURLWithPath: "/example/b/Map 1.pdf"))
    precondition(m.active?.id == archive && m.page == .files)
    print("PASS modern schema, recency, preview fallback, same-name file disambiguation")
  }
}
