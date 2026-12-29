import SwiftUI

struct Badge: View {
  let text: String, color: Color
  init(_ text: String, _ color: Color = .teal) {
    self.text = text
    self.color = color
  }
  var body: some View {
    Text(text).font(.system(size: 11, weight: .semibold)).foregroundStyle(color)
      .padding(.horizontal, 7).frame(height: 21).background(
        color.opacity(0.09), in: RoundedRectangle(cornerRadius: 6)
      ).fixedSize()
  }
}
struct Origin: View {
  let agent: Agent
  var body: some View {
    HStack(spacing: 4) {
      Glyph(
        agent == .codex ? "terminal" : "sun.max.fill", 11, agent == .codex ? .teal : Color(0xb1552a)
      )
      Text(agent.rawValue).font(.system(size: 11, weight: .semibold))
    }.foregroundStyle(agent == .codex ? Color.teal : Color(0xa44d26)).fixedSize()
  }
}
extension Desk {
  var displayName: String { stories[0].project == "独立会话" ? stories[0].title : name }
}
struct Board: View {
  @EnvironmentObject var m: Model
  func row(_ d: Desk, active: Bool) -> some View {
    let count = d.pending(m.seen).count
    let last = m.baseline(d)
    return Button {
      m.deskID = d.id
    } label: {
      VStack(alignment: .leading, spacing: 9) {
        HStack(spacing: 6) {
          if let last, d.date > last { Glyph("circle.fill", 7, .teal) }
          Text(d.displayName).font(.system(size: 14, weight: .semibold)).lineLimit(1)
          Spacer(minLength: 2)
          Text(shortDate(d.date)).font(.system(size: 11)).foregroundStyle(Color.muted)
        }
        Text(d.stories[0].project == "独立会话" ? d.shortPath : d.stories[0].title)
          .lineLimit(1).font(.system(size: 12)).foregroundStyle(Color.muted).truncationMode(.middle)
        HStack(spacing: 9) {
          ForEach(Agent.allCases, id: \.self) { a in if d.agents.contains(a) { Origin(agent: a) } }
          Spacer(minLength: 0)
          if count > 0 {
            Badge("\(count) 项", Color(0xb7511d))
          } else {
            Text("\(d.stories.count) 会话").font(.caption).foregroundStyle(Color.muted)
          }
        }.frame(height: 21)
      }.padding(12).frame(maxWidth: .infinity, alignment: .leading)
        .background(active ? Color.mist : Color.clear, in: RoundedRectangle(cornerRadius: 11))
        .overlay(RoundedRectangle(cornerRadius: 11).stroke(active ? Color(0xc7e2d5) : .clear))
    }.buttonStyle(Tap()).help(d.id)
  }
  var body: some View {
    let rows = m.filteredDesks
    let d = rows.first { $0.id == m.deskID } ?? rows.first
    HStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 0) {
        HStack(spacing: 7) {
          Text("协作台").font(.system(size: 18, weight: .bold))
          Text("近 7 天 · \(rows.count) 个目录").font(.system(size: 11)).foregroundStyle(Color.muted)
          Spacer()
          Tool("bookmark.circle", "将所有目录的当前进度记为已读") { m.markAllRead() }
          if m.busy {
            ProgressView().controlSize(.small)
          } else {
            Tool("arrow.clockwise", "重新读取本机记录  ⌘ R") { m.refresh(force: true) }
          }
        }.frame(height: 55).padding(.horizontal, 17)
        HStack(spacing: 2) {
          ForEach(Model.BoardFilter.allCases, id: \.self) { f in
            let chosen = m.boardFilter == f
            Button {
              m.boardFilter = f
            } label: {
              Text(f.rawValue).font(.system(size: 12, weight: chosen ? .semibold : .regular))
                .foregroundStyle(chosen ? Color.white : Color.muted).frame(maxWidth: .infinity)
                .frame(height: 27).background(
                  chosen ? Color.teal : Color.clear, in: RoundedRectangle(cornerRadius: 7))
            }.buttonStyle(Tap()).help(f == .shared ? "同一目录中有两种 Agent" : f.rawValue)
          }
        }.padding(3).background(Color.side, in: RoundedRectangle(cornerRadius: 9)).padding(
          .horizontal, 12
        ).padding(.bottom, 11)
        Button {
          m.panel = .inbox
        } label: {
          HStack(spacing: 6) {
            Glyph("clock.arrow.circlepath", 13, .teal)
            Text("离开之后").font(.system(size: 13, weight: .semibold))
            Spacer()
            let count = m.desks.filter { $0.date > (m.baseline($0) ?? .distantFuture) }.count
            Text(count == 0 ? "全部目录" : "\(count) 个目录更新").font(.caption)
            Glyph("chevron.right", 10, .teal)
          }.padding(.horizontal, 11).frame(height: 33).foregroundStyle(Color.teal)
            .background(Color.mist, in: RoundedRectangle(cornerRadius: 8))
        }.buttonStyle(Tap()).padding(.horizontal, 12).padding(.bottom, 10)
        ScrollViewReader { proxy in
          ScrollView {
            LazyVStack(spacing: 4) {
              ForEach(rows) { item in row(item, active: item.id == d?.id).id(item.id) }
            }
            .padding(.horizontal, 10)
          }.onChange(of: d?.id) { _, id in if let id { proxy.scrollTo(id) } }
        }
        Hair()
        HStack(spacing: 6) {
          Glyph("arrow.triangle.2.circlepath", 11)
          Text(m.busy ? "正在同步本机记录…" : stamp(m.snapshot, "HH:mm:ss") + " 更新 · 可见时每 20 秒刷新")
        }.font(.system(size: 11)).foregroundStyle(Color.muted).padding(.horizontal, 15).frame(
          height: 36)
      }.frame(width: 286).background(Color(0xfcfcf9))
      Color.hair.frame(width: 1)
      if let d {
        DeskView(d: d).id(d.id)
      } else {
        VStack(spacing: 13) {
          Image(nsImage: mark).resizable().frame(width: 78, height: 78)
          Text(m.busy ? "正在整理本机工作记录…" : (m.boardFilter == .new ? "还没有新的活动" : "没有符合条件的工作目录")).font(
            .headline)
          if !m.busy {
            Text(
              m.boardFilter == .shared
                ? "双端指近 7 天内在同一目录使用过两种 Agent。"
                : (m.boardFilter == .new
                  ? "切走再回来，可在这里看各目录更新。手动书签优先于自动记录。" : "可以切换筛选，或到全部会话中查看更早的记录。")
            ).foregroundStyle(Color.muted)
            Action("tray.full", "浏览全部会话") { m.change(.all) }
            if m.boardFilter != .all || !m.query.isEmpty {
              Action("arrow.uturn.left", "清除筛选") { m.change(.board) }
            }
          }
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
      }
    }
  }
}

struct DeskView: View {
  @EnvironmentObject var m: Model
  let d: Desk
  @State var tab = 0
  @State private var expanded = false
  @State private var more = false
  @State private var limit = 40
  var last: Date? { m.baseline(d) }
  var header: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 8) {
        Glyph("folder.fill", 15, .teal)
        Text(d.displayName).font(.system(size: 21, weight: .bold)).lineLimit(1).help(d.displayName)
        Spacer(minLength: 3)
        Action("checklist", "PR 清单") { m.openReport(d) }.help("生成可编辑的 Markdown 核对清单")
        Action("bookmark", "记住进度") { m.markRead(d) }.help("之后发生的活动会标为新增")
        Action("arrow.right.arrow.left", "交接", true) { m.openBrief(d) }
      }
      HStack(spacing: 5) {
        Button {
          m.reveal(d.stories[0].folder)
        } label: {
          Text(d.shortPath).font(.system(size: 12)).lineLimit(1).truncationMode(.middle)
            .foregroundStyle(Color.muted)
        }.buttonStyle(.plain).help(d.id)
        Spacer(minLength: 0)
        if let last = m.lastRead(d) {
          Text("手动记至 " + stamp(last)).font(.caption).foregroundStyle(Color.teal)
          Button {
            m.markRead(d, reset: true)
          } label: {
            Glyph("xmark.circle", 11)
          }.buttonStyle(.plain).help("清除阅读位置")
        }
      }
    }.padding(.bottom, 17)
  }
  func evidence(_ row: Record) -> some View {
    Button {
      m.jump(row.story)
    } label: {
      HStack(spacing: 8) {
        Text(stamp(row.trace.date, "MM/dd HH:mm:ss")).monospacedDigit().foregroundStyle(Color.muted)
          .fixedSize()
        Origin(agent: row.story.agent)
        Text(row.trace.label).lineLimit(1).truncationMode(.middle)
        Spacer(minLength: 0)
        Glyph("arrow.up.right", 10)
      }.font(.system(size: 11.5)).padding(.vertical, 3).contentShape(Rectangle())
    }.buttonStyle(Tap()).help(row.trace.path + "\n" + row.story.title)
      .contextMenu {
        Button("查看来源会话") { m.jump(row.story) }
        Button("复制路径") { m.copy(row.trace.path) }
      }
  }
  func issue(_ item: Finding) -> some View {
    let reviewed = m.seen.contains(item.id)
    let accent: Color = reviewed ? .muted : Color(0xa34b1a)
    return VStack(alignment: .leading, spacing: 7) {
      HStack(spacing: 7) {
        Badge(item.reason.rawValue, accent)
        Button {
          m.jump(item.source)
        } label: {
          Text(item.title).lineLimit(1).truncationMode(.middle).fontWeight(.semibold)
        }.buttonStyle(.plain)
        Spacer(minLength: 0)
        Button {
          m.review(item)
        } label: {
          HStack(spacing: 4) {
            Glyph(reviewed ? "arrow.uturn.backward" : "checkmark.circle", 12, .teal)
            Text(reviewed ? "撤销" : "标为已核对").font(.system(size: 12, weight: .medium))
              .foregroundStyle(
                Color.teal)
          }.padding(3)
        }.buttonStyle(Tap()).help("只更改提醒的显示状态")
      }
      Text(item.note).font(.system(size: 12)).foregroundStyle(Color.muted).fixedSize(
        horizontal: false, vertical: true)
      if !item.records.isEmpty {
        Text(verbatim: item.records.last!.trace.path).font(.system(size: 11, design: .monospaced))
          .lineLimit(1).truncationMode(.middle).textSelection(.enabled)
        if item.records.count > 4 {
          DisclosureGroup("展开全部 \(item.records.count) 条记录") {
            ForEach(item.records) { r in evidence(r) }
          }
        } else {
          ForEach(item.records) { r in evidence(r) }
        }
      }
    }.padding(13).background(
      reviewed ? Color.side : Color(0xfff7ea), in: RoundedRectangle(cornerRadius: 12))
  }
  func session(_ s: Story) -> some View {
    let phase = Phase.infer(s.activity.status, date: s.date, now: m.snapshot)
    let recent = phase == .recent || phase == .waiting || phase == .failed
    let turn = s.messages.first
    return VStack(alignment: .leading, spacing: 9) {
      HStack(spacing: 8) {
        Origin(agent: s.agent)
        Badge(phase.rawValue, recent ? Color(0xad5622) : .muted)
        if let last, s.date > last { Badge("新增") }
        if !s.activity.branch.isEmpty {
          Glyph("arrow.triangle.branch", 11)
          Text(s.activity.branch).font(.caption).foregroundStyle(Color.muted).lineLimit(1)
        }
        Spacer(minLength: 0)
        Text(stamp(s.date)).font(.caption).foregroundStyle(Color.muted).fixedSize()
        Tool(s.agent == .claude ? "doc.on.doc" : "arrow.up.right", s.resumeLabel, .teal) {
          m.resume(s)
        }
      }
      Button {
        m.jump(s)
      } label: {
        VStack(alignment: .leading, spacing: 6) {
          highlighted(s.title, m.searchTerms).font(.system(size: 14, weight: .semibold)).lineLimit(
            1)
          if let t = turn {
            highlighted(
              t.answer.isEmpty ? (t.ask.isEmpty ? t.fallback : t.ask.line) : t.answer.line,
              m.searchTerms
            )
            .font(.system(size: 12)).lineLimit(2).lineSpacing(3).foregroundStyle(Color.muted)
          }
        }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
      }.buttonStyle(.plain).help("查看会话与接力笺")
      if let event = s.activity.events.filter({ m.snapshot.timeIntervalSince($0.date) <= 604800 })
        .max(by: { $0.date < $1.date })
      {
        HStack(spacing: 6) {
          Glyph("clock.arrow.circlepath", 11, .teal)
          Text(event.label).lineLimit(1)
          Spacer()
          Text(
            "\(s.activity.events.filter { m.snapshot.timeIntervalSince($0.date) <= 604800 }.count) 条操作"
          )
        }.foregroundStyle(Color.teal).font(.system(size: 11.5)).help(event.path)
      }
    }.padding(.horizontal, 14).padding(.vertical, 11)
      .background(Color(0xf8f9f6), in: RoundedRectangle(cornerRadius: 11))
  }
  func catchUp(_ summary: CatchUp) -> some View {
    VStack(alignment: .leading, spacing: 9) {
      Button {
        expanded.toggle()
      } label: {
        HStack(spacing: 8) {
          Glyph("clock.arrow.circlepath", 14, .teal)
          Text(m.lastRead(d) == nil ? "离开之后" : "从书签开始").font(.system(size: 14, weight: .bold))
          Text(stamp(summary.since)).font(.caption).foregroundStyle(Color.muted)
          Spacer()
          Text(expanded ? "收起" : "查看变化").font(.system(size: 12, weight: .medium))
          Glyph(expanded ? "chevron.up" : "chevron.down", 10, .teal)
        }.contentShape(Rectangle())
      }.buttonStyle(.plain)
      HStack {
        Text(summary.title).font(.system(size: 13, weight: .medium))
        Spacer()
        if !summary.attention.isEmpty { Badge("\(summary.attention.count) 项需核对", Color(0x9a4316)) }
      }
      Text(
        "最近一轮 · \(summary.replied) 已回复，\(summary.blocked) 待答或异常，\(summary.stories.count - summary.replied - summary.blocked) 未确认结束"
      )
      .font(.caption).foregroundStyle(Color.muted)
      if expanded {
        Divider()
        ForEach(summary.stories) { story in
          Button {
            m.jump(story)
          } label: {
            HStack {
              Origin(agent: story.agent)
              Text(story.title).lineLimit(1)
              Spacer()
              Text(Phase.infer(story.activity.status, date: story.date, now: m.snapshot).rawValue)
                .font(.caption).foregroundStyle(Color.muted).fixedSize()
              Glyph("arrow.up.right", 10)
            }.contentShape(Rectangle())
          }.buttonStyle(.plain)
        }
        if !summary.events.isEmpty {
          DisclosureGroup("只看新增操作 · \(summary.events.count)") {
            ForEach(summary.events) { row in evidence(row) }
          }
        }
        if summary.since < m.snapshot.addingTimeInterval(-604800) {
          Text("仅含近 7 天活动").font(.caption)
        }
      }
    }.padding(13).frame(maxWidth: .infinity, alignment: .leading)
      .foregroundStyle(Color.teal).background(Color.mist, in: RoundedRectangle(cornerRadius: 12))
  }
  @ViewBuilder var sharedFiles: some View {
    Text("对照补丁的改动行，忽略上下文。记录中的行号可能与当前文件不同。").font(.caption).foregroundStyle(Color.muted)
    if d.files.isEmpty { Text("没有记录到多个会话写入同一文件。").foregroundStyle(Color.muted) }
    ForEach(d.files.prefix(limit)) { file in
      VStack(alignment: .leading, spacing: 8) {
        HStack {
          Badge(file.label, file.finding == nil ? .muted : Color(0xa34b1a))
          Text(d.relative(file.id)).lineLimit(1).truncationMode(.middle).help(file.id)
        }
        ForEach(file.history.suffix(4)) { row in evidence(row) }
        if file.history.count > 4 {
          DisclosureGroup("更早的写入") {
            ForEach(file.history.dropLast(4)) { row in evidence(row) }
          }
        }
      }.padding(12).background(Color.side, in: RoundedRectangle(cornerRadius: 10))
    }
  }
  @ViewBuilder var tests: some View {
    Button("查看 Shell 和手动修改的线索 › 磁盘核对") { tab = 5 }.buttonStyle(.plain).foregroundStyle(Color.teal)
    Text("按目录、分支和完整命令分组。编号区分同名分组，不展示参数内容。").font(.caption).foregroundStyle(Color.muted)
    if d.tests.isEmpty { Text("近期未读到支持的测试命令。").foregroundStyle(Color.muted) }
    ForEach(d.tests.prefix(limit)) { run in
      VStack(alignment: .leading, spacing: 8) {
        HStack {
          Badge(run.state.rawValue, run.state == .current ? .teal : Color(0xa34b1a))
          Text(run.name).font(.system(size: 13, weight: .semibold, design: .monospaced))
          Spacer()
          Text(run.row.branch.isEmpty ? "分支未知" : run.row.branch).font(.caption).lineLimit(1)
        }
        Text(verbatim: run.check.directory).font(.caption).foregroundStyle(Color.muted).lineLimit(1)
          .truncationMode(.middle)
        if let began = run.row.trace.began {
          Text(
            "最近执行  " + stamp(began, "MM/dd HH:mm:ss") + " → "
              + stamp(run.row.trace.date, "MM/dd HH:mm:ss")
          )
          .font(.caption).monospacedDigit()
        }
        evidence(run.row)
        if run.state != .current {
          Button("复制复测请求") { m.copy(run.request(d), "已复制复测请求，请检查后粘贴到原会话") }
            .buttonStyle(.plain).foregroundStyle(Color.teal).help("只复制请求和相对路径，不包含原始参数")
        }
        if !run.affected.isEmpty {
          DisclosureGroup("启动后有写入 · \(run.affected.count) 个文件") {
            ForEach(run.affected) { row in evidence(row) }
          }
        }
        if run.runs.count > 1 {
          DisclosureGroup("此前执行 · \(run.runs.count-1) 次") {
            ForEach(run.runs.dropFirst()) { row in evidence(row) }
          }
        }
      }.padding(12).background(Color.side, in: RoundedRectangle(cornerRadius: 10))
    }
    if !d.unchecked.isEmpty {
      Text("未见相应目录和分支的测试命令 · \(d.unchecked.count) 个文件").font(.headline)
      ForEach(d.unchecked.prefix(limit)) { row in evidence(row) }
    }
  }
  func section(_ label: String, _ count: Int, _ number: Int) -> some View {
    Button {
      tab = number
      limit = 40
    } label: {
      Text("\(label)  \(count)").font(.system(size: 13, weight: .semibold))
        .foregroundStyle(tab == number ? Color.teal : Color.muted).frame(height: 39)
        .overlay(alignment: .bottom) {
          if tab == number { Capsule().fill(Color.teal).frame(height: 2) }
        }
    }.buttonStyle(.plain)
  }
  var body: some View {
    let open = d.pending(m.seen)
    let reviewed = d.findings.filter { m.seen.contains($0.id) }
    let events = d.timeline
    let recap = last.map { CatchUp(d, since: $0, seen: m.seen) }
    let testCount = d.tests.count
    return VStack(alignment: .leading, spacing: 0) {
      header
      Hair()
      ScrollView {
        LazyVStack(alignment: .leading, spacing: 10) {
          if let recap, !recap.stories.isEmpty {
            catchUp(recap).padding(.top, 14)
          }
          HStack(spacing: 7) {
            Glyph(open.isEmpty ? "tray" : "flag.fill", 13, open.isEmpty ? .muted : .orange)
            Text(open.isEmpty ? "暂无待核对项" : "待核对  \(open.count)").font(
              .system(size: 14, weight: .semibold))
            Spacer()
            if !d.unchecked.isEmpty {
              Button("\(d.unchecked.count) 个文件未见对应测试 ›") {
                tab = 3
                limit = 40
              }
              .buttonStyle(.plain).font(.caption).foregroundStyle(Color.teal)
            }
            if open.count > 2 {
              Button(more ? "收起" : "展开全部") { more.toggle() }.buttonStyle(.plain).foregroundStyle(
                Color.teal)
            }
          }.padding(.top, 16)
          ForEach(open.prefix(more ? open.count : 2)) { f in issue(f) }
          if d.stories.contains(where: { $0.activity.partial }) {
            Text("部分日志仅取近期片段，可能遗漏早期修改和测试。").font(.caption).foregroundStyle(Color.muted)
          }
          HStack(spacing: 12) {
            section("会话", d.stories.count, 0)
            section("测试", testCount, 3)
            section("共改", d.files.count, 4)
            section("磁盘", m.disks[d.id]?.changes.count ?? 0, 5)
            section("操作", events.count, 1)
            section("已核对", reviewed.count, 2)
          }.frame(maxWidth: .infinity, alignment: .leading).background(alignment: .bottom) {
            Hair()
          }
          switch tab {
          case 0: ForEach(d.stories.prefix(limit)) { s in session(s) }
          case 1:
            if events.isEmpty { Text("近 7 天未读到支持的写入或测试命令。").foregroundStyle(Color.muted) }
            ForEach(events.prefix(limit)) { r in
              VStack(alignment: .leading, spacing: 4) {
                evidence(r)
                HStack {
                  if let last, r.trace.date > last { Badge("新增") }
                  Text(verbatim: r.trace.path).font(.caption).foregroundStyle(Color.muted)
                    .lineLimit(1).truncationMode(.middle).textSelection(.enabled)
                }
                Hair()
              }
            }
          case 3: tests
          case 4: sharedFiles
          case 5: DiskPanel(d: d)
          default:
            if reviewed.isEmpty { Text("已核对的提醒将显示在这里。").foregroundStyle(Color.muted) }
            ForEach(reviewed.prefix(limit)) { f in issue(f) }
          }
          if [
            d.stories.count, events.count, reviewed.count, max(testCount, d.unchecked.count),
            d.files.count, 0,
          ][tab] > limit {
            Action("arrow.down", "再看 40 条") { limit += 40 }
          }
          Text("仅依据本机日志推断，可能遗漏操作。行段重叠不一定冲突，测试退出成功也不等于覆盖全部修改。")
            .font(.caption).foregroundStyle(Color.muted).padding(.vertical, 8)
        }.padding(.trailing, 3).padding(.bottom, 16)
      }
    }.padding(.horizontal, 21).padding(.top, 21).frame(maxWidth: .infinity, maxHeight: .infinity)
  }
}

struct BriefEditor: View {
  @EnvironmentObject var m: Model
  let desk: Desk
  @State var target: Agent = .codex
  @State var selection = Set<String>()
  @State var draft = ""
  @State var edit = false
  var body: some View {
    VStack(alignment: .leading, spacing: 15) {
      HStack {
        Glyph("arrow.right.arrow.left", 18, .teal)
        Text("交接工作").font(.title2.bold())
        Spacer()
        Tool("xmark", "关闭") { m.panel = nil }.keyboardShortcut(.cancelAction)
      }
      if edit {
        Text("交给 \(target.rawValue) · 复制前检查路径和隐私，补充下一步。").foregroundStyle(Color.muted)
        TextEditor(text: $draft).font(.system(size: 13)).lineSpacing(4).padding(10)
          .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.hair)).frame(height: 340)
        HStack {
          Action("chevron.left", "放弃编辑，返回") { edit = false }
          Spacer()
          Action("doc.on.doc", "复制交接内容", true) {
            m.copy(draft, "已复制，请粘贴到 " + target.rawValue)
            m.panel = nil
          }.disabled(draft.trim.isEmpty)
        }
      } else {
        Picker("接手工具", selection: $target) {
          ForEach(Agent.allCases, id: \.self) { a in Text(a.rawValue).tag(a) }
        }.pickerStyle(.segmented)
        Text("选择要交接的会话 · 同目录的相关提醒会一并附上").foregroundStyle(Color.muted)
        ScrollView {
          LazyVStack(alignment: .leading, spacing: 12) {
            ForEach(desk.stories) { s in
              Toggle(
                isOn: Binding(
                  get: { selection.contains(s.id) },
                  set: { on in
                    if on { selection.insert(s.id) } else { selection.remove(s.id) }
                  })
              ) {
                HStack {
                  Origin(agent: s.agent)
                  Text(s.title).lineLimit(1)
                  Spacer()
                  Text(shortDate(s.date)).foregroundStyle(Color.muted)
                }
              }.toggleStyle(.checkbox)
            }
          }.padding(10)
        }.frame(height: 246).background(Color.side, in: RoundedRectangle(cornerRadius: 10))
        HStack {
          Text("仅生成可编辑文字，不会自动发送。").foregroundStyle(Color.muted)
          Spacer()
          Action("text.alignleft", "预览交接内容", true) {
            draft = desk.brief(to: target, seen: m.seen, selection: selection)
            edit = true
          }.disabled(selection.isEmpty)
        }
      }
    }.padding(26).frame(width: 580).background(Color.white).onAppear {
      if let s = desk.stories.first {
        selection = [s.id]
        target = s.agent == .codex ? .claude : .codex
      }
    }
  }
}

struct ReportEditor: View {
  @EnvironmentObject var m: Model
  let desk: Desk
  @State var draft: String
  var body: some View {
    VStack(alignment: .leading, spacing: 15) {
      HStack {
        Glyph("checklist", 18, .teal)
        Text("PR 核对清单").font(.title2.bold())
        Spacer()
        Tool("xmark", "关闭") { m.panel = nil }.keyboardShortcut(.cancelAction)
      }
      Text("不含对话、绝对路径或命令参数。复制前请检查相对文件名是否适合分享。")
        .foregroundStyle(Color.muted)
      TextEditor(text: $draft).font(.system(size: 13, design: .monospaced)).padding(10)
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.hair)).frame(height: 330)
      HStack {
        Text("仅复制 Markdown，不会自动发布。").foregroundStyle(Color.muted)
        Spacer()
        Action("doc.on.doc", "复制清单", true) {
          m.copy(draft, "已复制 PR 清单")
          m.panel = nil
        }.disabled(draft.trim.isEmpty)
      }
    }.padding(24).frame(width: 600).background(Color.white)
  }
}

struct ReturnInbox: View {
  @EnvironmentObject var m: Model
  @State private var day = false
  var body: some View {
    let items =
      day
      ? m.desks.filter { $0.date > m.snapshot.addingTimeInterval(-86400) }.map {
        ReturnItem(
          desk: $0, summary: CatchUp($0, since: m.snapshot.addingTimeInterval(-86400), seen: m.seen)
        )
      } : m.returns
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Glyph("clock.arrow.circlepath", 18, .teal)
        Text("离开之后").font(.title2.bold())
        Spacer()
        Picker("", selection: $day) {
          Text("上次进度").tag(false)
          Text("近 24 小时").tag(true)
        }.labelsHidden().pickerStyle(.segmented).frame(width: 190)
        Tool("xmark", "关闭") { m.panel = nil }.keyboardShortcut(.cancelAction)
      }
      Text(
        "\(items.count) 个目录更新   ·   \(items.reduce(0){$0+$1.summary.blocked}) 个会话待答或异常   ·   \(items.reduce(0){$0+$1.summary.attention.count}) 项新增待核对"
      )
      .font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.teal)
      Hair()
      ScrollView {
        LazyVStack(alignment: .leading, spacing: 10) {
          if items.isEmpty {
            Text(day ? "近 24 小时未见更新。" : "还没有新增记录。可切换到近 24 小时浏览最近活动。")
              .foregroundStyle(Color.muted).padding(.vertical, 30)
          }
          ForEach(items) { entry in
            let s = entry.summary
            Button {
              m.boardFilter = .all
              m.query = ""
              m.filter()
              m.deskID = entry.id
              m.panel = nil
            } label: {
              VStack(alignment: .leading, spacing: 7) {
                HStack {
                  Text(entry.desk.displayName).font(.headline).lineLimit(1)
                  Spacer()
                  Text(shortDate(entry.desk.date)).font(.caption).foregroundStyle(Color.muted)
                  Glyph("chevron.right", 11)
                }
                Text(s.title).font(.system(size: 12)).foregroundStyle(Color.muted)
                if let issue = s.attention.first {
                  HStack {
                    Badge(issue.reason.rawValue, Color(0xa34b1a))
                    Text(issue.title).lineLimit(1)
                  }
                } else if let story = s.stories.first {
                  HStack {
                    Origin(agent: story.agent)
                    Text(story.title).lineLimit(1)
                  }
                }
                Text("\(s.replied) 已回复 · \(s.blocked) 待答或异常 · 从 \(stamp(s.since)) 起")
                  .font(.caption).foregroundStyle(Color.muted)
              }.padding(12).background(Color.side, in: RoundedRectangle(cornerRadius: 10))
                .contentShape(Rectangle())
            }.buttonStyle(Tap()).help(entry.id)
          }
        }
      }.frame(height: 342)
      Text("手动书签优先，否则按离开协作台时已读取的进度计算。仅含近 7 天记录。")
        .font(.caption).foregroundStyle(Color.muted)
    }.padding(24).frame(width: 575).background(Color.white)
  }
}
