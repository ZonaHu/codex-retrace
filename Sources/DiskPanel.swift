import SwiftUI

struct DiskPanel: View {
  @EnvironmentObject var m: Model
  let d: Desk
  func group(_ title: String, _ items: [String]) -> some View {
    DisclosureGroup("\(title) · \(items.count)") {
      LazyVStack(alignment: .leading, spacing: 6) {
        ForEach(items, id: \.self) { name in
          Text(verbatim: name).font(.system(size: 12, design: .monospaced)).textSelection(.enabled)
        }
      }.frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 8)
    }.padding(10).background(Color.side, in: RoundedRectangle(cornerRadius: 10))
  }
  var body: some View {
    let review = m.disks[d.id]
    let busy = m.scanning.contains(d.id)
    VStack(alignment: .leading, spacing: 12) {
      Text(tr("核对日志之外的修改", "Check changes outside session logs")).font(.headline)
      Text(
        tr(
          "选择项目或子目录，读取常见源码与配置。首次对照文件时间和测试记录，之后可重扫，对比两次内容。只在内存中保存文件路径、时间和摘要。",
          "Select a project folder to compare source and config file times with test runs. Scan again to compare content. Paths, times and digests stay in memory."
        )
      )
      .font(.system(size: 12)).foregroundStyle(Color.muted).lineSpacing(4).fixedSize(
        horizontal: false, vertical: true)
      HStack {
        Action("folder", tr("选择目录", "Choose folder"), review == nil) { m.scanDisk(d, choose: true) }
        if review != nil {
          Action("arrow.clockwise", tr("重新核对", "Rescan"), true) { m.scanDisk(d, choose: false) }
          Button(tr("清空快照", "Clear snapshots")) { m.disks.removeValue(forKey: d.id) }.buttonStyle(
            .plain)
        }
        if busy { ProgressView().controlSize(.small) }
      }.disabled(busy)
      if let review {
        Text(verbatim: review.latest.root.path).font(.caption).textSelection(.enabled)
        Text(
          tr(
            "快照 \(stamp(review.initial.date,"HH:mm:ss")) → \(stamp(review.latest.date,"HH:mm:ss")) · \(review.latest.entries.count) 个文件",
            "Snapshots \(stamp(review.initial.date,"HH:mm:ss")) → \(stamp(review.latest.date,"HH:mm:ss")) · Files: \(review.latest.entries.count)"
          )
        )
        .font(.system(size: 13, weight: .semibold))
        if review.latest.partial || review.initial.partial {
          Text(
            tr(
              "部分文件跳过或读取受限，结果可能不完整。",
              "Some files were skipped or unreadable. Results may be incomplete.")
          ).foregroundStyle(Color.orange)
        }
        if review.latest.date != review.initial.date {
          group(tr("相比首次快照的内容变化", "Changes since the first snapshot"), review.changes)
        }
        if let since = m.baseline(d), since <= review.latest.date {
          group(
            tr("进度记录后更新过的文件", "Files modified since the bookmark"),
            review.touched(after: since, within: d.id).map(d.relative))
        }
        let pairs = review.comparisons(d)
        if pairs.isEmpty {
          Text(tr("没有可供对照的成功命令。", "No passing commands to compare.")).foregroundStyle(Color.muted)
        }
        ForEach(pairs, id: \.0.id) { test, paths in
          group(
            test.name + " · " + tr("", "Updated since ")
              + stamp(test.row.trace.began ?? test.row.trace.date)
              + tr(" 后更新", ""),
            paths.map(d.relative))
        }
        Text(
          tr(
            "时间来自文件系统，切分支或格式化也会更新时间。无法确认作者、当时内容或测试覆盖。PR 清单会附本次快照的核对结果。",
            "Switching branches or formatting may change timestamps. They cannot establish authorship, past content or test coverage. The PR checklist includes these results."
          )
        ).font(.caption)
          .foregroundStyle(Color.muted)
      }
      Text(
        tr(
          "不会自动重扫。跳过隐藏项、符号链接、常见依赖和构建目录。上限 4,000 个文件、每个 2 MB、合计 128 MB。",
          "Manual scans only. Skips hidden files, symlinks and common dependency and build folders. Up to 4,000 files, 2 MB each and 128 MB total."
        )
      ).font(.caption)
        .foregroundStyle(Color.muted)
    }.padding(.vertical, 6)
  }
}
