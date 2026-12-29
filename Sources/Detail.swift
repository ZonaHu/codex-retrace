import QuickLookUI
import SwiftUI

struct Detail: View {
  let hit: Hit
  @EnvironmentObject var m: Model
  @State var kind = tr("全部", "All")
  @State var showAll = false
  @State var limit = 20
  var s: Story { hit.story }
  var messages: [Exchange] {
    if showAll || m.searchTerms.isEmpty { return s.messages }
    let terms = m.searchTerms.filter { term in s.body.has(term) && !s.meta.has(term) }
    let needles = terms.isEmpty ? m.searchTerms : terms
    let matches = s.messages.filter { t in needles.contains { t.corpus.has($0) } }
    return matches.isEmpty
      ? s.messages : matches.sorted { a, b in a.id == hit.exchange && b.id != hit.exchange }
  }
  var banner: some View {
    HStack {
      VStack(alignment: .leading, spacing: 9) {
        HStack(spacing: 6) {
          Glyph(s.archived ? "archivebox" : "folder", 12, .teal)
          Text(s.agent.rawValue + " · " + s.project).lineLimit(1)
          if s.archived { Text(tr("· 已归档", "· Archived")) }
        }.font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.teal)
        Text(verbatim: s.title).font(.system(size: 22, weight: .bold)).lineSpacing(1).lineLimit(2)
          .minimumScaleFactor(0.83).help(s.title).textSelection(.enabled)
        Text(
          stamp(s.date, "yyyy.MM.dd  HH:mm")
            + tr("   ·   \(s.messages.count) 轮对话", "   ·   Turns: \(s.messages.count)")
        ).font(
          .system(size: 12, weight: .medium)
        ).foregroundStyle(Color.muted)
      }.padding(.leading, 22).frame(maxWidth: .infinity, alignment: .leading)
      Color.clear.frame(minWidth: 156, idealWidth: 224, maxWidth: 260).layoutPriority(-1)
    }.frame(height: 147)
      .background {
        GeometryReader { g in
          Image(nsImage: coast).resizable().frame(width: g.size.width, height: g.size.height)
        }
      }
      .clipShape(RoundedRectangle(cornerRadius: 15))
  }
  var actions: some View {
    let starred = m.stars.contains(s.id)
    let t =
      s.messages.first { $0.id == hit.exchange } ?? s.messages.first(where: { !$0.answer.isEmpty })
      ?? s.messages.first
    let clip = Clip(thread: s, turn: t, product: nil)
    let added = m.clips.contains { $0.id == clip.id }
    return HStack(spacing: 8) {
      Action("arrow.up.right", s.resumeLabel, true) { m.resume(s) }
      Action(
        added ? "checkmark" : "plus", added ? tr("已加入接力笺", "In notes") : tr("加入接力笺", "Add to notes")
      ) { m.toggle(clip) }.help(
        tr("加入命中的一轮或最近有回复的一轮", "Add the matching turn or the latest answered turn"))
      Spacer(minLength: 0)
      Tool(starred ? "star.fill" : "star", tr("切换星标", "Toggle star"), starred ? .orange : .muted) {
        m.star(s.id)
      }
      Tool("folder", tr("在访达中显示工作目录", "Reveal working folder in Finder")) { m.reveal(s.folder) }
      Menu {
        Button(tr("复制会话 ID", "Copy session ID")) { m.copy(s.rawID) }
        if s.agent == .codex { Button(tr("复制会话链接", "Copy session link")) { m.copy(s.link) } }
        Button(tr("复制工作目录", "Copy working folder")) { m.copy(s.cwd) }
        if !s.files.isEmpty {
          Button(tr("显示成果目录", "Reveal outputs folder")) {
            m.reveal(s.folder.appendingPathComponent("outputs"))
          }
        }
      } label: {
        Glyph("ellipsis.circle", 16).frame(width: 24, height: 29)
      }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
    }.padding(.top, 14)
  }
  func tabs(_ related: Int) -> some View {
    HStack(spacing: 23) {
      ForEach(Page.allCases, id: \.self) { p in
        let count = p == .files ? s.files.count : (p == .timeline ? s.messages.count : related)
        let selected = m.page == p
        Button {
          m.page = p
        } label: {
          HStack(spacing: 5) {
            Text(p.label).font(.system(size: 14, weight: .semibold))
            Text("\(count)").font(.system(size: 11, weight: .medium, design: .rounded)).padding(
              .horizontal, 5
            ).padding(.vertical, 2).background(
              selected ? Color.mist : Color.side, in: RoundedRectangle(cornerRadius: 5))
          }.foregroundStyle(selected ? Color.teal : Color.muted).frame(height: 43)
            .overlay(alignment: .bottom) {
              if selected { Capsule().fill(Color.teal).frame(height: 2) }
            }
        }.buttonStyle(.plain)
      }
      Spacer()
    }.padding(.top, 10)
  }
  @ViewBuilder func fileRow(_ f: Product) -> some View {
    let clip = Clip(thread: s, turn: nil, product: f)
    HStack(spacing: 8) {
      Image(nsImage: NSWorkspace.shared.icon(forFile: f.id)).resizable().frame(
        width: 34, height: 34)
      VStack(alignment: .leading, spacing: 5) {
        highlighted(f.name, m.searchTerms).lineLimit(1).truncationMode(.middle).font(
          .system(size: 13, weight: .medium))
        Text(stamp(f.date) + "  ·  " + f.size).font(.system(size: 11)).foregroundStyle(Color.muted)
      }
      Spacer(minLength: 3)
      if !f.directory
        && [
          "png", "jpg", "jpeg", "heic", "mp4", "m4v", "mov", "pdf", "txt", "md", "webp", "gif",
          "mp3", "m4a", "wav", "srt",
        ].contains(f.ext)
      {
        Tool("eye", tr("快速查看", "Quick Look")) { Previewer.shared.show(f.url) }
      }
      Tool("folder", tr("在访达中显示", "Reveal in Finder")) { m.reveal(f.url) }
      Tool(
        m.clips.contains { $0.id == clip.id } ? "checkmark.circle.fill" : "plus.circle",
        tr("在接力笺中添加或移除此路径", "Add or remove this path from notes"), .teal
      ) { m.toggle(clip) }
    }.padding(.horizontal, 11).padding(.vertical, 10).background(
      hit.file == f.name ? Color.mist : Color(0xf7f8f5), in: RoundedRectangle(cornerRadius: 10)
    ).contentShape(Rectangle())
      .help(f.name).contextMenu {
        Button(tr("在访达中显示", "Reveal in Finder")) { m.reveal(f.url) }
        Button(tr("复制路径", "Copy path")) { m.copy(f.id) }
      }.onDrag { NSItemProvider(object: f.url as NSURL) }
  }
  @ViewBuilder var files: some View {
    if s.files.isEmpty {
      empty(
        tr("没有可列出的本地成果", "No local outputs to show"),
        tr(
          "仅列出 Documents/Codex 工作目录下 outputs 的第一层内容。",
          "Only top-level outputs in Documents/Codex workspaces are listed."))
    } else {
      let categories = [
        tr("全部", "All"), tr("应用", "Apps"), tr("文档", "Docs"), tr("影音", "Media"), tr("图片", "Images"),
        tr("文件夹", "Folders"), tr("其他", "Other"),
      ].filter { k in
        k == tr("全部", "All") || s.files.contains { $0.kind == k }
      }
      let fs = s.files.filter { kind == tr("全部", "All") || $0.kind == kind }.sorted { a, b in
        if a.name == hit.file || b.name == hit.file {
          return a.name == hit.file && b.name != hit.file
        }
        let x = a.name.key.match(m.searchTerms)
        let y = b.name.key.match(m.searchTerms)
        return x && !y
      }
      HStack {
        Text(tr("工作目录中的成果", "Outputs")).font(.system(size: 12)).foregroundStyle(Color.muted)
        Spacer()
        Picker("", selection: $kind) { ForEach(categories, id: \.self) { Text($0).tag($0) } }
          .labelsHidden().fixedSize()
        Tool("folder", tr("显示全部成果", "Show all outputs")) {
          m.reveal(s.folder.appendingPathComponent("outputs"))
        }
      }
      ForEach(fs) { f in fileRow(f) }
    }
  }
  func empty(_ title: String, _ note: String) -> some View {
    VStack(spacing: 10) {
      Glyph("square.stack.3d.up", 26, .teal)
      Text(title).font(.headline)
      Text(note).font(.system(size: 12)).foregroundStyle(Color.muted).multilineTextAlignment(
        .center)
    }.frame(maxWidth: .infinity).padding(38)
  }
  @ViewBuilder var timeline: some View {
    if !s.files.isEmpty && m.searchTerms.isEmpty {
      let f = s.files.first { $0.ext == "app" } ?? s.files[0]
      Button {
        m.page = .files
      } label: {
        HStack(spacing: 9) {
          Glyph("shippingbox", 14, .orange)
          Text(f.name).lineLimit(1).truncationMode(.middle)
          Spacer()
          Text(tr("查看 \(s.files.count) 个成果", "View outputs (\(s.files.count))")).foregroundStyle(
            Color.teal
          ).fixedSize()
          Glyph("chevron.right", 10, .teal)
        }.font(.system(size: 12, weight: .medium)).padding(12).background(
          Color(0xf8f6ed), in: RoundedRectangle(cornerRadius: 9))
      }.buttonStyle(.plain).padding(.bottom, 5)
    }
    let items = messages
    if items.isEmpty {
      empty(
        tr("本机没有对话内容", "No conversation saved locally"),
        tr("请从原工具查看完整历史。", "Open the original tool for the full history."))
    }
    if !m.searchTerms.isEmpty && (items.count < s.messages.count || showAll) {
      HStack {
        Text(
          showAll
            ? tr("最近的对话在前", "Newest first")
            : tr("命中 \(items.count) 轮", "Matching turns: \(items.count)")
        ).foregroundStyle(Color.muted)
        Spacer()
        Button(showAll ? tr("只看命中", "Matches only") : tr("查看全部对话", "All turns")) {
          showAll.toggle()
          limit = 20
        }.buttonStyle(.plain).foregroundStyle(Color.teal)
      }.font(.system(size: 12, weight: .medium))
    }
    ForEach(items.prefix(limit)) { t in
      TurnCard(s: s, t: t)
    }
    if items.count > limit {
      Action("arrow.down", tr("再看 20 轮", "Show 20 more")) { limit += 20 }.padding(10)
    }
  }
  var body: some View {
    let links = s.related(in: m.library.stories)
    VStack(spacing: 0) {
      banner
      actions
      tabs(links.count)
      Hair()
      ScrollView {
        LazyVStack(alignment: .leading, spacing: 10) {
          switch m.page {
          case .files: files
          case .timeline: timeline
          case .related:
            if links.isEmpty {
              empty(
                tr("还没找到关联会话", "No related sessions yet"),
                tr(
                  "同一工作目录、会话 ID 和工作目录引用会出现在这里。",
                  "Look here for shared working folders and references to session IDs or folders."))
            }
            ForEach(links, id: \.0.id) { entry in
              Button {
                m.jump(entry.0)
              } label: {
                HStack {
                  VStack(alignment: .leading, spacing: 7) {
                    Text(entry.0.title).font(.system(size: 14, weight: .semibold)).lineLimit(2)
                    Text(entry.1 + "  ·  " + shortDate(entry.0.date)).foregroundStyle(Color.muted)
                      .font(.system(size: 12))
                  }
                  Spacer()
                  Glyph("arrow.up.right", 12, .teal)
                }.padding(14).background(Color.side, in: RoundedRectangle(cornerRadius: 10))
              }.buttonStyle(.plain)
            }
          }
        }.padding(.top, 15).padding(.bottom, 26).padding(.trailing, 2)
      }.id(m.page)
    }.padding(.horizontal, 24).padding(.top, 20).frame(
      maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
  }
}
struct TurnCard: View {
  let s: Story, t: Exchange
  @EnvironmentObject var m: Model
  @State var expanded = false
  var body: some View {
    let clip = Clip(thread: s, turn: t, product: nil)
    let included = m.clips.contains { $0.id == t.id }
    VStack(alignment: .leading, spacing: 10) {
      HStack(spacing: 7) {
        Glyph("clock", 11)
        Text(stamp(t.date, tr("M 月 d 日  HH:mm", "MMM d, HH:mm"))).font(
          .system(size: 11, weight: .medium)
        )
        .foregroundStyle(Color.muted)
        Spacer()
        Tool("doc.on.doc", tr("复制这轮问答", "Copy this turn")) { m.copy(t.ask + "\n\n" + t.answer) }
        Tool(
          included ? "checkmark.circle.fill" : "plus.circle",
          tr("将这一轮加入或移出接力笺", "Add or remove this turn from notes"), .teal
        ) {
          m.toggle(clip)
        }
      }
      if !expanded, let term = m.searchTerms.first(where: { t.corpus.has($0) }),
        !t.ask.cut(90).key.has(term), !t.answer.cut(170).key.has(term)
      {
        let raw = t.ask.key.has(term) ? t.ask : t.answer
        if let match = raw.range(of: term, options: .caseInsensitive) {
          let start =
            raw.index(match.lowerBound, offsetBy: -18, limitedBy: raw.startIndex) ?? raw.startIndex
          highlighted(
            "…" + String(raw[start...].prefix(92)).replace(#"\s+"#, " ") + "…", m.searchTerms
          ).font(.system(size: 12)).lineSpacing(3).lineLimit(3).padding(9).frame(
            maxWidth: .infinity, alignment: .leading
          ).background(Color.side, in: RoundedRectangle(cornerRadius: 6))
        }
      }
      if !t.ask.isEmpty {
        highlighted(expanded ? t.ask : t.ask.cut(480), m.searchTerms)
          .font(.system(size: 14, weight: .semibold)).lineSpacing(4).lineLimit(expanded ? nil : 3)
          .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
      }
      if !t.answer.isEmpty {
        highlighted(expanded ? t.answer : t.answer.cut(800).plain, m.searchTerms)
          .font(.system(size: 13.5)).lineSpacing(5).lineLimit(expanded ? nil : 7).textSelection(
            .enabled
          ).foregroundStyle(Color(0x3e5351)).fixedSize(horizontal: false, vertical: true)
      } else {
        Text(t.fallback).font(.system(size: 12)).foregroundStyle(Color.muted)
      }
      if t.ask.count > 45 || t.answer.count > 110 || t.ask.contains("\n") || t.answer.contains("\n")
      {
        Button {
          expanded.toggle()
        } label: {
          HStack(spacing: 5) {
            Text(expanded ? tr("收起", "Collapse") : tr("展开原文", "Show more"))
            Glyph(expanded ? "chevron.up" : "chevron.down", 10, .teal)
          }
          .foregroundStyle(Color.teal).font(.system(size: 12, weight: .semibold))
        }.buttonStyle(.plain)
      }
    }.padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 17).frame(
      maxWidth: .infinity, alignment: .leading
    )
    .background(.white, in: RoundedRectangle(cornerRadius: 12)).overlay(
      RoundedRectangle(cornerRadius: 12).strokeBorder(Color.hair))
  }
}
final class Previewer: NSObject, QLPreviewPanelDataSource {
  static let shared = Previewer()
  var file: URL?
  func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int { file == nil ? 0 : 1 }
  func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> QLPreviewItem! {
    file as NSURL?
  }
  func show(_ url: URL) {
    file = url
    guard let panel = QLPreviewPanel.shared() else { return }
    panel.dataSource = self
    panel.reloadData()
    panel.makeKeyAndOrderFront(nil)
  }
}
