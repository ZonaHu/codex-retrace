import CryptoKit
import Darwin
import Foundation

// One explicit action per scan. Nothing here runs on launch, refresh or a timer.
struct SourceSnapshot {
  struct Entry {
    let digest: Data
    let date: Date
  }
  let root: URL, date: Date, entries: [String: Entry], partial: Bool
  static let extensions: Set<String> = [
    "c", "cpp", "cc", "h", "hpp", "m", "mm", "swift", "rs", "go", "java", "kt", "kts", "dart", "py",
    "rb", "php",
    "cs", "scala", "js", "ts", "jsx", "tsx", "mjs", "cjs", "vue", "svelte", "css", "scss", "html",
    "sql", "sh", "zsh",
    "lua", "ex", "exs", "hs", "gradle", "toml", "yaml", "yml", "proto", "graphql", "json", "xml",
    "zig", "clj",
  ]
  static let ignored: Set<String> = [
    "build", "dist", "target", "out", "DerivedData", "Pods", "venv",
    "vendor", "node_modules", "coverage", "__pycache__", "Carthage", "Library", "Pods.xcodeproj",
  ]
  static func allowed(_ url: URL, in desk: String) -> Bool {
    let root = url.standardizedFileURL.path
    let parent = URL(fileURLWithPath: desk).standardizedFileURL.path
    return (root == parent || root.hasPrefix(parent + "/")) && root != "/" && root != home.path
      && url.resolvingSymlinksInPath().standardizedFileURL.path == root
  }
  static func scan(_ url: URL, desk: String) throws -> SourceSnapshot {
    guard allowed(url, in: desk),
      (try url.resourceValues(forKeys: [.isDirectoryKey])).isDirectory == true
    else { throw CocoaError(.fileReadNoPermission) }
    let start = Date()
    var partial = false
    var visited = 0
    var bytes = 0
    var files = [String: Entry]()
    let keys: [URLResourceKey] = [
      .isRegularFileKey, .isDirectoryKey, .isSymbolicLinkKey, .fileSizeKey,
      .contentModificationDateKey, .isUbiquitousItemKey,
    ]
    guard
      let items = fm.enumerator(
        at: url, includingPropertiesForKeys: keys,
        options: [.skipsHiddenFiles, .skipsPackageDescendants],
        errorHandler: { _, _ in
          partial = true
          return true
        })
    else { throw CocoaError(.fileReadNoPermission) }
    for case let file as URL in items {
      visited += 1
      guard visited <= 30000, files.count < 4000 else {
        partial = true
        break
      }
      guard let values = try? file.resourceValues(forKeys: Set(keys)) else {
        partial = true
        items.skipDescendants()
        continue
      }
      if values.isSymbolicLink != false || values.isUbiquitousItem == true
        || (values.isDirectory == true && ignored.contains(file.lastPathComponent))
      {
        items.skipDescendants()
        continue
      }
      guard values.isRegularFile == true,
        extensions.contains(file.pathExtension.lowercased())
          || ["Makefile", "Dockerfile", "Gemfile", "Podfile"].contains(file.lastPathComponent)
      else { continue }
      guard let size = values.fileSize, size >= 0, size <= 2_000_000,
        let modified = values.contentModificationDate
      else {
        partial = true
        continue
      }
      bytes += size
      if bytes > 128_000_000 {
        partial = true
        break
      }
      let fd = Darwin.open(file.path, O_RDONLY | O_NOFOLLOW_ANY | O_NONBLOCK)
      guard fd >= 0 else {
        partial = true
        continue
      }
      let data: Data? = autoreleasepool {
        let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        defer { try? handle.close() }
        var info = stat()
        guard fstat(fd, &info) == 0, (info.st_mode & S_IFMT) == S_IFREG,
          info.st_size == size
        else { return nil }
        do { return try handle.read(upToCount: size + 1) ?? Data() } catch { return nil }
      }
      guard let data, data.count == size else {
        partial = true
        continue
      }
      files[file.standardizedFileURL.path] = Entry(
        digest: Data(SHA256.hash(data: data)), date: modified)
    }
    return SourceSnapshot(
      root: url.standardizedFileURL, date: start, entries: files, partial: partial)
  }
}

struct DiskReview {
  let initial: SourceSnapshot, latest: SourceSnapshot
  init(_ result: SourceSnapshot, previous: DiskReview? = nil) {
    initial = previous?.initial.root == result.root ? previous!.initial : result
    latest = result
  }
  var changes: [String] {
    let paths = Set(initial.entries.keys).union(latest.entries.keys)
    return paths.sorted().compactMap { p in
      let label: String
      switch (initial.entries[p], latest.entries[p]) {
      case (nil, .some): label = initial.partial ? tr("首次读到", "First seen") : tr("新增", "Added")
      case (.some, nil): label = latest.partial ? tr("未读到", "Not found") : tr("移除", "Removed")
      case (let old?, let new?) where old.digest != new.digest:
        label = tr("内容改变", "Content changed")
      default: return nil
      }
      return label + " · " + String(p.dropFirst(latest.root.path.count + 1))
    }
  }
  func touched(after time: Date, within folder: String) -> [String] {
    let prefix = folder == "/" ? "/" : folder + "/"
    return latest.entries.compactMap { path, entry in
      path.hasPrefix(prefix) && entry.date >= time ? path : nil
    }.sorted()
  }
  func comparisons(_ desk: Desk) -> [(TestRun, [String])] {
    desk.tests.compactMap { test in
      let root = latest.root.path
      let dir = test.check.directory
      guard test.row.trace.date <= latest.date, test.state != .failed,
        dir == root || dir.hasPrefix(root + "/") || root.hasPrefix(dir + "/") || dir == "/"
      else { return nil }
      return (test, touched(after: test.row.trace.began ?? test.row.trace.date, within: dir))
    }
  }
  func summary(_ desk: Desk) -> String {
    var lines = [
      tr(
        "\n\n**磁盘核对 · \(stamp(latest.date)) · \(latest.entries.count) 个源码和配置文件**",
        "\n\n**Disk check · \(stamp(latest.date)) · \(latest.entries.count) source and config files**"
      ),
      tr(
        "仅比较文件时间与命令启动时间，不能证明测试覆盖或识别作者。",
        "File times are compared with command start times. They cannot establish authorship or test coverage."
      ),
    ]
    if latest.partial { lines.append(tr("扫描不完整。", "Scan incomplete.")) }
    if initial.date != latest.date {
      lines.append(
        tr("与首次快照相比有 \(changes.count) 项变化。", "Changes since the first snapshot: \(changes.count)."))
    }
    for (test, paths) in comparisons(desk) where !paths.isEmpty {
      lines.append(
        tr(
          "- [ ] \(test.name) · \(stamp(test.row.trace.date)) · 启动后有 \(paths.count) 个文件的修改时间更新",
          "- [ ] \(test.name) · \(stamp(test.row.trace.date)) · Files with newer timestamps since launch: \(paths.count)"
        ))
      lines += paths.prefix(20).map { "  - `\(desk.relative($0))`" }
      if paths.count > 20 { lines.append(tr("  - 仅列前 20 项", "  - First 20 only")) }
    }
    return lines.joined(separator: "\n")
  }
}
