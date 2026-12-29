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
      Text("核对日志之外的修改").font(.headline)
      Text("选择项目或子目录，读取常见源码与配置。首次对照文件时间和测试记录，之后可重扫，对比两次内容。只在内存中保存文件路径、时间和摘要。")
        .font(.system(size: 12)).foregroundStyle(Color.muted).lineSpacing(4).fixedSize(
          horizontal: false, vertical: true)
      HStack {
        Action("folder", "选择目录", review == nil) { m.scanDisk(d, choose: true) }
        if review != nil {
          Action("arrow.clockwise", "重新核对", true) { m.scanDisk(d, choose: false) }
          Button("清空快照") { m.disks.removeValue(forKey: d.id) }.buttonStyle(.plain)
        }
        if busy { ProgressView().controlSize(.small) }
      }.disabled(busy)
      if let review {
        Text(verbatim: review.latest.root.path).font(.caption).textSelection(.enabled)
        Text(
          "快照 \(stamp(review.initial.date,"HH:mm:ss")) → \(stamp(review.latest.date,"HH:mm:ss")) · \(review.latest.entries.count) 个文件"
        )
        .font(.system(size: 13, weight: .semibold))
        if review.latest.partial || review.initial.partial {
          Text("部分文件跳过或读取受限，结果可能不完整。").foregroundStyle(Color.orange)
        }
        if review.latest.date != review.initial.date {
          group("相比首次快照的内容变化", review.changes)
        }
        if let since = m.baseline(d), since <= review.latest.date {
          group("进度记录后更新过的文件", review.touched(after: since, within: d.id).map(d.relative))
        }
        let pairs = review.comparisons(d)
        if pairs.isEmpty { Text("没有可供对照的成功命令。").foregroundStyle(Color.muted) }
        ForEach(pairs, id: \.0.id) { test, paths in
          group(
            test.name + " · " + stamp(test.row.trace.began ?? test.row.trace.date) + " 后更新",
            paths.map(d.relative))
        }
        Text("时间来自文件系统，切分支或格式化也会更新时间。无法确认作者、当时内容或测试覆盖。PR 清单会附本次快照的核对结果。").font(.caption)
          .foregroundStyle(Color.muted)
      }
      Text("不会自动重扫。跳过隐藏项、符号链接、常见依赖和构建目录。上限 4,000 个文件、每个 2 MB、合计 128 MB。").font(.caption)
        .foregroundStyle(Color.muted)
    }.padding(.vertical, 6)
  }
}
