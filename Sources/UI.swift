import SwiftUI
import UniformTypeIdentifiers

extension Color {
  init(_ c: Int) {
    self.init(
      red: Double(c >> 16) / 255, green: Double((c >> 8) & 255) / 255, blue: Double(c & 255) / 255)
  }
  static let ink = Color(0x163536), muted = Color(0x627775), faint = Color(0x83918e),
    teal = Color(0x09665f), mist = Color(0xe3f1ea), hair = Color(0xe4e8e3), side = Color(0xf2f4ee),
    orange = Color(0xd96531)
}
let palette: [Color] = [
  Color.teal, Color(0x4873a3), Color(0x976444), Color(0x7966a1), Color(0xbf623e),
]
let mark = NSImage(named: "Mark") ?? NSImage()
let coast = NSImage(named: "Coast") ?? NSImage()
struct Hair: View { var body: some View { Color.hair.frame(height: 1) } }
struct Glyph: View {
  var icon: String
  var size: CGFloat = 13
  var color: Color = .muted
  init(_ icon: String, _ size: CGFloat = 13, _ color: Color = .muted) {
    self.icon = icon
    self.size = size
    self.color = color
  }
  var body: some View {
    Image(systemName: icon).font(.system(size: size, weight: .medium)).foregroundStyle(color)
  }
}
struct Tap: ButtonStyle {
  var primary = false
  func makeBody(configuration: Configuration) -> some View {
    Face(configuration: configuration, primary: primary)
  }
  struct Face: View {
    let configuration: ButtonStyleConfiguration
    let primary: Bool
    @State var hover = false
    func shade() -> Color {
      if primary { return hover ? Color(0x084f4c) : .teal }
      return hover ? Color.ink.opacity(0.069) : .clear
    }
    var body: some View {
      configuration.label.contentShape(Rectangle()).background(
        shade(), in: RoundedRectangle(cornerRadius: 8)
      )
      .opacity(configuration.isPressed ? 0.6 : 1).onHover { hover = $0 }
    }
  }
}
struct Action: View {
  let symbol: String, label: String, primary: Bool, run: () -> Void
  init(_ symbol: String, _ label: String, _ primary: Bool = false, run: @escaping () -> Void) {
    self.symbol = symbol
    self.label = label
    self.primary = primary
    self.run = run
  }
  var body: some View {
    Button(action: run) {
      HStack(spacing: 6) {
        Glyph(symbol, 12, primary ? .white : .teal)
        Text(label).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(
          primary ? .white : Color.teal)
      }.padding(.horizontal, 12).frame(height: 32).overlay(
        RoundedRectangle(cornerRadius: 8).stroke(primary ? Color.clear : Color.hair))
    }.buttonStyle(Tap(primary: primary)).fixedSize()
  }
}
struct Tool: View {
  let symbol: String, tip: String, color: Color, run: () -> Void
  init(_ symbol: String, _ tip: String, _ color: Color = .muted, run: @escaping () -> Void) {
    self.symbol = symbol
    self.tip = tip
    self.color = color
    self.run = run
  }
  var body: some View {
    Button(action: run) { Glyph(symbol, 14, color).frame(width: 29, height: 29) }.buttonStyle(Tap())
      .help(tip).accessibilityLabel(tip)
  }
}
func highlighted(_ s: String, _ terms: [String]) -> Text {
  guard !terms.isEmpty else { return Text(verbatim: s) }
  var t = AttributedString(s)
  for term in terms {
    if let r = t.range(of: term, options: .caseInsensitive) {
      t[r].backgroundColor = Color(0xffe5ab)
      t[r].foregroundColor = Color(0x713c16)
    }
  }
  return Text(t)
}
struct Rail: View {
  @EnvironmentObject var m: Model
  func item(_ scope: Scope, _ symbol: String, _ label: String, _ count: Int, _ hue: Color = .muted)
    -> some View
  {
    let chosen = m.scope == scope
    return Button {
      m.change(scope)
    } label: {
      HStack(spacing: 10) {
        Glyph(symbol, symbol == "circle.fill" ? 8 : 14, chosen ? .teal : hue).frame(width: 17)
        Text(label).font(.system(size: 13, weight: chosen ? .semibold : .regular)).lineLimit(1)
        Spacer(minLength: 2)
        Text("\(count)").font(.system(size: 11, weight: .medium, design: .rounded)).foregroundStyle(
          chosen ? Color.teal : Color.muted)
      }.foregroundStyle(chosen ? Color.teal : Color.ink).padding(.horizontal, 10).frame(height: 35)
        .background(chosen ? Color(0xdcebe2) : .clear, in: RoundedRectangle(cornerRadius: 8))
    }.buttonStyle(Tap()).help(label)
  }
  var body: some View {
    let stories = m.library.stories
    VStack(alignment: .leading, spacing: 2) {
      HStack(spacing: 9) {
        Image(nsImage: mark).resizable().frame(width: 42, height: 42)
        VStack(alignment: .leading, spacing: 2) {
          Text(tr("回线", "Retrace")).font(.system(size: 20, weight: .bold)).tracking(2)
          Text(tr("RETRACE  3.2", "VERSION  3.2")).font(
            .system(size: 9, weight: .bold, design: .rounded)
          ).tracking(2.1)
            .foregroundStyle(Color.muted)
        }
      }.padding(.leading, 5).padding(.top, 40).padding(.bottom, 23)
      item(.board, "square.grid.2x2", tr("协作台", "Board"), m.desks.count)
      item(.all, "tray.full", tr("全部会话", "All sessions"), stories.count)
      item(.agent(.codex), "terminal", "Codex", stories.filter { $0.agent == .codex }.count)
      item(.agent(.claude), "sun.max", "Claude Code", stories.filter { $0.agent == .claude }.count)
      item(
        .products, "shippingbox", tr("有成果", "Outputs"), stories.filter { !$0.files.isEmpty }.count)
      item(
        .starred, "star", tr("我的星标", "Starred"), stories.filter { m.stars.contains($0.id) }.count)
      item(.archived, "archivebox", tr("已归档", "Archived"), stories.filter(\.archived).count)
      Hair().padding(.horizontal, 8).padding(.vertical, 14)
      Text(tr("工作区", "WORKSPACES")).font(.system(size: 11, weight: .semibold)).foregroundStyle(
        Color.muted
      ).padding(
        .leading, 11
      ).padding(.bottom, 6)
      ScrollView {
        VStack(spacing: 1) {
          ForEach(m.projects, id: \.0) { p in
            let hue = palette[p.0.utf8.reduce(0) { ($0 + Int($1)) % 5 }]
            item(
              .project(p.0), p.0 == tr("独立会话", "Standalone") ? "square.stack" : "circle.fill", p.0,
              p.1, hue)
          }
        }
      }.scrollIndicators(.hidden)
      Hair().padding(.horizontal, 8).padding(.vertical, 10)
      Button {
        m.panel = .info
      } label: {
        HStack(spacing: 9) {
          Glyph("lock.shield", 16, .teal)
          VStack(alignment: .leading, spacing: 4) {
            Text(tr("仅在本机", "Local only")).font(.system(size: 12, weight: .semibold))
            Text(
              m.shortcut ? tr("⌃⌥空格 唤起", "⌃⌥Space to toggle") : tr("使用说明与快捷键", "Help & shortcuts")
            ).font(.system(size: 11)).lineLimit(1)
              .minimumScaleFactor(0.82).foregroundStyle(Color.muted)
          }
          Spacer(minLength: 0)
          Glyph("questionmark.circle")
        }.padding(9)
      }.buttonStyle(Tap()).padding(.bottom, 12)
    }.padding(.horizontal, 12).frame(width: 182).background(Color.side)
  }
}
struct ResumeMenu: View {
  @EnvironmentObject var m: Model
  let story: Story
  var body: some View {
    if story.agent == .codex {
      Button(tr("在终端续接 Codex", "Resume Codex in Terminal")) {
        m.resume(story, inTerminal: true)
      }
    }
    if let command = story.resumeCommand {
      Button(tr("复制续接命令", "Copy resume command")) { m.copy(command) }
    }
    Button(tr("复制会话 ID", "Copy session ID")) { m.copy(story.rawID) }
    if story.agent == .codex {
      Button(tr("复制会话链接", "Copy session link")) { m.copy(story.link) }
    }
  }
}

// A single click here navigates away. Wait for the double-click before replacing the row.
struct SessionLink<Label: View>: View {
  @EnvironmentObject var m: Model
  let story: Story
  @ViewBuilder var label: () -> Label
  var body: some View {
    label().contentShape(Rectangle())
      .gesture(TapGesture(count: 2).exclusively(before: TapGesture()).onEnded { gesture in
        switch gesture {
        case .first: m.resume(story)
        case .second: m.jump(story)
        }
      })
      .accessibilityElement(children: .combine)
      .accessibilityAddTraits(.isButton)
      .accessibilityAction { m.jump(story) }
      .accessibilityAction(named: Text(story.resumeLabel)) { m.resume(story) }
      .contextMenu {
        Button(story.resumeLabel) { m.resume(story) }
        ResumeMenu(story: story)
      }
      .help(tr("单击预览，双击续接原会话", "Click to preview, double-click to resume"))
  }
}

struct Results: View {
  @EnvironmentObject var m: Model
  func row(_ hit: Hit) -> some View {
    let s = hit.story
    let active = m.selected == s.id
    return Button {
      m.pick(hit)
    } label: {
      VStack(alignment: .leading, spacing: 7) {
        HStack(spacing: 5) {
          if m.stars.contains(s.id) { Glyph("star.fill", 10, .orange) }
          if s.archived { Glyph("archivebox", 10) }
          Text(s.agent.rawValue + " · " + s.project).foregroundStyle(palette[s.colorKey]).lineLimit(
            1)
          Spacer()
          if !s.files.isEmpty {
            Glyph("paperclip", 10)
            Text("\(s.files.count)").foregroundStyle(Color.muted)
          }
          Text(shortDate(s.date)).foregroundStyle(Color.muted).padding(.leading, 3)
        }.font(.system(size: 11, weight: .medium))
        highlighted(s.title, m.searchTerms).font(.system(size: 14, weight: .semibold)).lineLimit(1)
        HStack(spacing: 4) {
          if hit.file != nil { Glyph("doc", 11, .teal) }
          highlighted(hit.snippet.isEmpty ? tr("本机仅有标题", "Title only") : hit.snippet, m.searchTerms)
            .lineLimit(1)
            .font(.system(size: 12)).foregroundStyle(Color.muted)
        }
      }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 13).frame(height: 88)
        .background(active ? Color.mist : Color.clear, in: RoundedRectangle(cornerRadius: 10))
        .overlay(
          RoundedRectangle(cornerRadius: 10).stroke(active ? Color(0xc7e2d5) : .clear, lineWidth: 1)
        )
    }.buttonStyle(Tap())
      .simultaneousGesture(TapGesture(count: 2).onEnded { m.resume(s) })
      .contextMenu {
        Button(s.resumeLabel) { m.resume(s) }
        ResumeMenu(story: s)
        Divider()
        Button(m.stars.contains(s.id) ? tr("移除星标", "Unstar") : tr("添加星标", "Star")) { m.star(s.id) }
        Button(tr("查看工作目录", "Reveal working folder")) { m.reveal(s.folder) }
      }.help(s.title + tr("\n双击或回车续接原会话", "\nDouble-click or press Return to resume"))
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack {
        Text(m.query.isEmpty ? m.scope.label : tr("搜索结果", "Search results")).font(
          .system(size: 16, weight: .semibold)
        )
        .lineLimit(1)
        Text("\(m.hits.count)").font(.system(size: 12, weight: .medium)).foregroundStyle(
          Color.muted)
        Spacer()
        if m.busy {
          ProgressView().controlSize(.small)
        } else {
          Tool("arrow.clockwise", tr("刷新  ⌘ R", "Refresh ⌘R")) { m.refresh(force: true) }
        }
      }.padding(.horizontal, 18).frame(height: 54)
      ScrollViewReader { proxy in
        ScrollView {
          LazyVStack(spacing: 4) {
            ForEach(m.hits) { h in row(h).id(h.id) }
          }.padding(.horizontal, 10).padding(.vertical, 2)
        }.onChange(of: m.selected) { _, id in proxy.scrollTo(id) }
          .onChange(of: m.searchTerms) { _, _ in proxy.scrollTo(m.selected, anchor: .top) }
      }
      Hair()
      HStack(spacing: 6) {
        Glyph("arrow.up.arrow.down", 10)
        Text(tr("选择", "Select"))
        Spacer()
        Text(tr("双击或 ↩ 续接原会话", "Double-click or ↩ to resume"))
      }.font(.system(size: 11)).foregroundStyle(Color.muted).padding(.horizontal, 20).frame(
        height: 36)
    }.frame(width: 300).background(Color(0xfcfcf9))
  }
}
struct Workspace: View {
  @EnvironmentObject var m: Model
  @FocusState var typing: Bool
  @State var over = false
  var header: some View {
    HStack(spacing: 12) {
      Glyph("magnifyingglass", 17, .teal)
      TextField(
        tr("搜索会话、回复、文件名，或拖入文件反查", "Search sessions, replies or files, or drop a file here"),
        text: $m.query
      )
      .textFieldStyle(.plain).font(.system(size: 15)).focused($typing)
      if m.scope != .all && m.scope != .board {
        Button {
          m.searchWorkspace()
        } label: {
          HStack(spacing: 5) {
            Text(m.scope.label).font(.system(size: 12)).lineLimit(1)
            Glyph("xmark", 9, .teal)
          }.padding(.horizontal, 9).frame(height: 24).foregroundStyle(Color.teal).background(
            Color.mist, in: Capsule())
        }.buttonStyle(.plain).help(tr("移除筛选，在全部会话中查找", "Clear filters and search all sessions"))
      }
      if !m.query.isEmpty {
        Tool("xmark.circle.fill", tr("清除搜索", "Clear search")) {
          m.query = ""
          typing = true
        }
      } else {
        Text("⌘ K").font(.system(size: 12, weight: .medium)).foregroundStyle(Color.muted).padding(
          .horizontal, 7
        ).padding(.vertical, 3).background(Color.side, in: RoundedRectangle(cornerRadius: 5))
      }
      Color.hair.frame(width: 1, height: 22).padding(.horizontal, 4)
      Action(
        "square.stack.3d.up", tr("接力笺  \(m.clips.count)", "Notes \(m.clips.count)"),
        !m.clips.isEmpty
      ) { m.panel = .relay }
    }.padding(.horizontal, 23).frame(height: 64).background(Color.white)
  }
  var body: some View {
    HStack(spacing: 0) {
      Rail()
      Color.hair.frame(width: 1)
      VStack(spacing: 0) {
        header
        Hair()
        if m.library.limited || !m.error.isEmpty {
          Text(
            m.error.isEmpty
              ? tr(
                "部分对话不可用，仍可搜索本机标题和成果。",
                "Some turns are unavailable. You can still search local titles and outputs.")
              : m.error
          ).font(.system(size: 12)).padding(
            8
          ).frame(maxWidth: .infinity).background(Color(0xffe6bc))
        }
        if m.scope == .board {
          Board()
        } else {
          HStack(spacing: 0) {
            Results()
            Color.hair.frame(width: 1)
            if let hit = m.active {
              Detail(hit: hit).id(hit.id + "|" + m.searchTerms.joined(separator: " "))
            } else {
              VStack(spacing: 14) {
                Image(nsImage: mark).resizable().frame(width: 84, height: 84)
                Text(
                  m.busy
                    ? tr("正在整理本地记录…", "Reading local history…")
                    : (m.scope == .starred && m.query.isEmpty
                      ? tr("还没有星标", "No starred sessions yet")
                      : tr("没有匹配的会话", "No matching sessions"))
                ).font(.title3.weight(.medium))
                if !m.busy {
                  Text(
                    m.scope == .all
                      ? tr("试试更短的关键词，或拖入另一个文件。", "Try a shorter search or drop another file.")
                      : tr("当前搜索范围为「\(m.scope.label)」", "Searching in \(m.scope.label)")
                  )
                  .foregroundStyle(Color.muted)
                  if m.scope != .all {
                    Action("magnifyingglass", tr("在全部会话中找", "Search all sessions")) {
                      m.searchWorkspace()
                    }
                  } else {
                    Action("arrow.counterclockwise", tr("重置搜索", "Reset search")) {
                      m.change(.all)
                      m.refresh(force: true)
                    }
                  }
                }
              }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
          }
        }
      }
    }.background(Color.white).foregroundStyle(Color.ink).tint(Color.teal).preferredColorScheme(
      .light
    )
    .frame(minWidth: 1020, minHeight: 640)
    .overlay(alignment: .bottom) {
      if !m.toast.isEmpty {
        Text(m.toast).font(.system(size: 13, weight: .medium)).padding(.horizontal, 18).padding(
          .vertical, 10
        ).foregroundColor(.white).background(Color.ink, in: Capsule()).padding(.bottom, 22)
          .allowsHitTesting(false)
      }
    }
    .overlay {
      if over {
        ZStack {
          Color.teal.opacity(0.1)
          Text(tr("松开文件，反查来源会话", "Drop to find the source session")).font(.title2.bold())
            .foregroundColor(.white).padding(25).background(
              Color.teal, in: RoundedRectangle(cornerRadius: 16))
        }.allowsHitTesting(false)
      }
    }
    .onDrop(of: [UTType.fileURL], isTargeted: $over) { providers in
      guard let p = providers.first else { return false }
      p.loadDataRepresentation(forTypeIdentifier: UTType.fileURL.identifier) { d, _ in
        guard let d, let u = URL(dataRepresentation: d, relativeTo: nil), u.isFileURL else {
          return
        }
        DispatchQueue.main.async { m.locate(u) }
      }
      return true
    }.sheet(item: $m.panel) { p in
      Group {
        if p == .inbox {
          ReturnInbox()
        } else if p == .info {
          Guide()
        } else if p == .brief, let d = m.draftDesk {
          BriefEditor(desk: d)
        } else if p == .report, let d = m.draftDesk {
          ReportEditor(desk: d, draft: d.report(seen: m.seen) + (m.disks[d.id]?.summary(d) ?? ""))
        } else {
          Relay()
        }
      }.environmentObject(m).foregroundStyle(
        Color.ink
      ).tint(Color.teal).preferredColorScheme(.light)
    }
    .onChange(of: m.focus) { _, _ in
      typing = true
      DispatchQueue.main.async {
        NSApp.sendAction(#selector(NSText.selectAll(_:)), to: nil, from: nil)
      }
    }
  }
}
