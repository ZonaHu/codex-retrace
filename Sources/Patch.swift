import Foundation

// Keep positions and short-lived block digests only. Never put patch text in a Story.
struct Patch {
  struct Edit {
    let old: Range<Int>, new: Range<Int>
    let removed: String?, added: String?
  }
  let edits: [Edit]
  var label: String {
    edits.prefix(3).map { part in
      let r = part.new.isEmpty ? part.old : part.new
      return r.count < 2 ? "L\(r.lowerBound)" : "L\(r.lowerBound)–\(r.upperBound-1)"
    }.joined(separator: ", ") + (edits.count > 3 ? " …" : "")
  }

  static func unified(_ text: String) -> Patch? {
    guard text.utf8.count < 512 * 1024 else { return nil }
    var hunks = [[String: Any]]()
    var lines = [String]()
    for raw in text.components(separatedBy: "\n") {
      if raw.hasPrefix("@@ ") {
        if !hunks.isEmpty { hunks[hunks.count - 1]["lines"] = lines }
        lines = []
        let words = raw.split(separator: " ")
        guard words.count >= 4, words[3] == "@@", words[1].first == "-", words[2].first == "+"
        else { return nil }
        func span(_ token: Substring) -> (Int, Int)? {
          let pair = token.dropFirst().split(separator: ",", omittingEmptySubsequences: false)
          guard pair.count <= 2, let start = Int(pair[0]),
            let count = pair.count == 2 ? Int(pair[1]) : 1
          else { return nil }
          return (start, count)
        }
        guard let (a, b) = span(words[1]), let (c, d) = span(words[2]) else { return nil }
        hunks.append(["oldStart": a, "newStart": c, "oldLines": b, "newLines": d])
      } else if !hunks.isEmpty && !raw.isEmpty {
        lines.append(raw)
      }
    }
    guard !hunks.isEmpty else { return nil }
    hunks[hunks.count - 1]["lines"] = lines
    return parse(hunks)
  }

  static func parse(_ hunks: [[String: Any]]) -> Patch? {
    var edits = [Edit]()
    var offset = 0
    for h in hunks {
      guard let a = h["oldStart"] as? Int, let b = h["newStart"] as? Int,
        let n = h["oldLines"] as? Int, let m = h["newLines"] as? Int,
        [a, b, n, m].allSatisfy({ (0...100_000_000).contains($0) }),
        let lines = h["lines"] as? [String]
      else { return nil }
      var x = a + (n == 0 ? 1 : 0)
      var y = b + (m == 0 ? 1 : 0)
      let endX = x + n
      let endY = y + m
      var removed = [String]()
      var added = [String]()
      func flush() {
        if removed.isEmpty && added.isEmpty { return }
        func digest(_ lines: [String]) -> String? {
          lines.isEmpty ? nil : privateKey(lines.joined(separator: "\n"))
        }
        edits.append(
          Edit(
            old: (x - removed.count)..<x, new: (y - added.count)..<y,
            removed: digest(removed), added: digest(added)))
        removed = []
        added = []
      }
      for line in lines {
        switch line.first {
        case "-":
          removed.append(String(line.dropFirst()))
          x += 1
        case "+":
          added.append(String(line.dropFirst()))
          y += 1
        case " ":
          flush()
          x += 1
          y += 1
        case "\\": continue
        default: return nil
        }
        if edits.count > 256 { return nil }
      }
      flush()
      guard x == endX && y == endY else { return nil }
    }
    guard !edits.isEmpty, edits.count <= 256 else { return nil }
    var next = 1
    for part in edits {
      guard part.old.lowerBound >= next, part.new.lowerBound == part.old.lowerBound + offset
      else { return nil }
      offset += part.new.count - part.old.count
      next = part.old.upperBound
    }
    return Patch(edits: edits)
  }
}

struct SharedFile: Identifiable {
  let id: String, history: [Record]
  let finding: Finding?
  var label: String { finding?.reason.label ?? tr("记录行段分开", "Separate lines") }

  // Replay edits in log order. A location from a previous version is shifted by
  // intervening edits. Missing evidence invalidates coordinates, never implies safety.
  init(path: String, oldestFirst rows: [Record]) {
    id = path
    history = rows
    struct Segment {
      let row: Record, edit: Patch.Edit
      var span: Range<Int>
    }
    var live = [Segment]()
    var incomplete = false
    var strong: Finding?
    let title = (path as NSString).lastPathComponent
    var previous: Record?
    for row in rows {
      defer { previous = row }
      if let previous, previous.trace.date == row.trace.date || previous.branch != row.branch {
        live.removeAll()
        incomplete = true
      }
      guard let patch = row.trace.patch, live.count + patch.edits.count <= 512 else {
        incomplete = true
        live.removeAll()
        continue
      }
      // Descending coordinates leave earlier edit positions unchanged.
      for edit in patch.edits.reversed() {
        var next = [Segment]()
        for var old in live {
          if old.span.upperBound <= edit.old.lowerBound {
            next.append(old)
          } else if old.span.lowerBound >= edit.old.upperBound {
            let shift = edit.new.count - edit.old.count
            old.span = (old.span.lowerBound + shift)..<(old.span.upperBound + shift)
            next.append(old)
          } else {
            if old.row.story.id != row.story.id {
              let exact = old.span == edit.old && old.edit.added == edit.removed
              let undo = exact && old.edit.removed == edit.added
              let reason: Finding.Reason = undo ? .reverted : .intersect
              let note =
                undo
                ? tr(
                  "后一次补丁把这段内容改回了原样。请确认回退是否符合预期。",
                  "A later patch restored the original text. Check whether the revert was intentional."
                )
                : (exact
                  ? tr(
                    "后一次补丁替换了前一次写入的内容，请检查两次修改是否都保留了。",
                    "A later patch replaced an earlier edit. Check that both intended changes survived."
                  )
                  : tr(
                    "两次补丁涉及同一行段，行号按已知修改推算。请对照两边的意图。",
                    "These patches touch the same lines. Positions are estimates based on recorded edits. Compare both changes."
                  ))
              if strong == nil || reason.priority <= strong!.reason.priority {
                strong = Finding(
                  reason: reason, title: title, note: note,
                  source: row.story, records: [old.row, row])
              }
            }
            // A partially replaced block cannot be replayed as a whole.
            if !edit.old.contains(old.span) { incomplete = true }
          }
        }
        live = next
      }
      for edit in patch.edits where !edit.new.isEmpty {
        live.append(Segment(row: row, edit: edit, span: edit.new))
      }
      if patch.edits.contains(where: { $0.new.isEmpty }) { incomplete = true }
    }
    if let strong {
      finding = strong
    } else if incomplete, let last = rows.last,
      let other = rows.dropLast().last(where: { $0.story.id != last.story.id })
    {
      finding = Finding(
        reason: .overlap, title: title,
        note: tr(
          "同一文件有多个会话写入。补丁、分支或顺序证据不足，无法可靠比较行段。",
          "Multiple sessions wrote this file. Incomplete patch, branch or timing data prevents a reliable line comparison."
        ),
        source: last.story, records: [other, last])
    } else {
      finding = nil
    }
  }
}
