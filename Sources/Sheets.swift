import SwiftUI

struct Guide: View {
  @EnvironmentObject var m: Model
  func section(_ icon: String, _ title: String, _ description: String) -> some View {
    HStack(alignment: .top, spacing: 14) {
      Glyph(icon, 16, .teal).frame(width: 22)
      VStack(alignment: .leading, spacing: 5) {
        Text(title).font(.system(size: 14, weight: .semibold))
        Text(description).font(.system(size: 13)).lineSpacing(4).fixedSize(
          horizontal: false, vertical: true
        ).foregroundStyle(Color.muted)
      }
    }
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 19) {
      HStack(spacing: 10) {
        Image(nsImage: mark).resizable().frame(width: 57, height: 57)
        VStack(alignment: .leading, spacing: 4) {
          Text(tr("回线  3.2", "Retrace 3.2")).font(.title2.bold())
          Text(
            tr(
              "本机有 \(m.library.stories.count) 个会话，\(m.library.stories.flatMap(\.messages).count) 轮对话，\(m.library.stories.flatMap(\.files).count) 项成果。",
              "On this Mac: \(m.library.stories.count) sessions, \(m.library.stories.flatMap(\.messages).count) turns and \(m.library.stories.flatMap(\.files).count) outputs."
            )
          ).foregroundStyle(Color.muted)
        }
      }
      Hair()
      section(
        "magnifyingglass", tr("找回一句话", "Search both tools"),
        tr(
          "⌘ 1 协作台，⌘ K 搜索。单击预览，双击或回车续接。Claude Code 用终端，Codex 优先桌面端。右键可复制命令。",
          "⌘1 Board · ⌘K Search. Click to preview, double-click or press Return to resume. Claude Code opens in Terminal. Codex tries desktop first. Right-click to copy the command."
        ))
      section(
        "doc.viewfinder", tr("从文件找回会话", "Find a session by file"),
        tr(
          "拖入文件优先查写入记录，再查 Codex 成果目录或文件名。同目录不代表同一任务，共同修改也不一定冲突。",
          "Drop a file to find recorded writes, then output paths or filenames. Sharing a folder or a file doesn't always mean there's a conflict."
        ))
      section(
        "clock.arrow.circlepath", tr("回来后先看这里", "Catch up before committing"),
        tr(
          "回线会记住离开协作台窗口时的读取时间。手动「记住进度」优先。看共同修改的行段和测试的先后顺序，再预览 PR 清单。",
          "The board remembers when you left. A manual bookmark takes priority. Compare edits and test times, then preview a PR checklist."
        ))
      section(
        "square.stack.3d.up", tr("跨会话接力", "Hand off work"),
        tr(
          "「记住进度」标记已读，「交接」附上选中会话和相关提醒。也可以点 ⊕ 手动收集片段。只复制，不自动发送。",
          "Bookmark marks activity as read. Handoff includes selected sessions and alerts. Use ⊕ to collect excerpts. Nothing is sent automatically."
        ))
      section(
        "lock.shield", tr("隐私与范围", "Privacy & limits"),
        tr(
          "默认只读本机会话与成果索引，不联网。「磁盘」需手动选择目录，快照退出即清空。记录可能有遗漏。本机保存进度、核对标记、星标及跳转偏好。",
          "Retrace reads local history offline. Disk scans only run on folders you choose. Snapshots expire on quit. Logs may be incomplete. Progress, review marks, stars and preferences stay local."
        )
      )
      Hair()
      HStack {
        Text(
          m.shortcut
            ? tr("⌃ ⌥ 空格唤起  ·  ⌘ R 刷新  ·  ⌘ Q 退出", "⌃⌥Space to toggle · ⌘R refresh · ⌘Q quit")
            : tr("⌘ R 刷新  ·  ⌘ Q 退出", "⌘R refresh · ⌘Q quit")
        ).foregroundStyle(
          Color.muted)
        Spacer()
        Action("checkmark", tr("知道了", "Got it"), true) { m.panel = nil }.keyboardShortcut(
          .defaultAction)
      }
    }.padding(28).frame(width: 535).background(Color.white)
  }
}
struct Relay: View {
  @EnvironmentObject var m: Model
  @State var draft = ""
  @State var editing = false
  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      HStack {
        Glyph("square.stack.3d.up", 20, .teal)
        Text(tr("接力笺", "Clipboard notes")).font(.title2.bold())
        Spacer()
        Tool("xmark", tr("关闭", "Close")) { m.panel = nil }.keyboardShortcut(.cancelAction)
      }
      if m.clips.isEmpty {
        VStack(spacing: 16) {
          Image(nsImage: mark).resizable().frame(width: 88, height: 88)
          Text(tr("把几段对话，带到同一个新开头。", "Bring excerpts together")).font(.headline)
          Text(tr("点问答或成果旁的 ⊕ 收集，再来这里整理。", "Click ⊕ next to a turn or output to collect it here."))
            .foregroundStyle(Color.muted)
          if let h = m.active {
            Action("plus", tr("加入当前会话的最近一轮", "Add the latest turn"), true) {
              let t = h.story.messages.first { !$0.answer.isEmpty } ?? h.story.messages.first
              m.toggle(Clip(thread: h.story, turn: t, product: nil))
            }
          }
        }.frame(maxWidth: .infinity).frame(height: 310)
      } else if editing {
        Text(
          tr(
            "可直接修改下方文字。复制前请检查路径和私人信息。",
            "Edit below. Check paths and private information before copying.")
        ).foregroundStyle(Color.muted)
        TextEditor(text: $draft).font(.system(size: 14)).lineSpacing(4).padding(12).overlay(
          RoundedRectangle(cornerRadius: 10).stroke(Color.hair)
        ).frame(height: 335)
        HStack {
          Text(tr("约 \(draft.count) 字", "\(draft.count) characters")).foregroundStyle(Color.muted)
          Spacer()
          Action("chevron.left", tr("放弃编辑，返回", "Discard edits")) { editing = false }
          Action("doc.on.doc", tr("复制接力笺", "Copy notes"), true) {
            m.copy(draft, tr("已复制，可粘贴到新会话", "Copied. Paste into a new session."))
            m.panel = nil
          }.disabled(draft.trim.isEmpty)
        }
      } else {
        Text(
          tr(
            "已选 \(m.clips.count) 项  ·  每轮最多摘取 350 字提问、840 字回复，文件只附路径。",
            "\(m.clips.count) selected · Up to 350 prompt and 840 reply characters per turn. Files include paths only."
          )
        ).foregroundStyle(
          Color.muted)
        ScrollView {
          VStack(spacing: 7) {
            ForEach(m.clips) { c in
              HStack {
                Glyph(c.product == nil ? "bubble.left.and.bubble.right" : "doc", 15, .teal)
                VStack(alignment: .leading, spacing: 4) {
                  Text(c.label).lineLimit(1).fontWeight(.medium)
                  Text(c.turn?.ask.line ?? c.thread.title).font(.system(size: 12)).lineLimit(1)
                    .foregroundStyle(Color.muted)
                }
                Spacer()
                Tool("minus.circle", tr("移除", "Remove")) { m.toggle(c) }
              }.padding(9).background(Color.side, in: RoundedRectangle(cornerRadius: 9))
            }
          }
        }.frame(height: 214)
        Text(tr("接下来想做什么？", "What should happen next?")).font(.headline)
        TextField(
          tr("留空会生成通用接续说明", "Leave blank for general instructions"), text: $m.goal, axis: .vertical
        ).lineLimit(2...3).textFieldStyle(
          .plain
        ).padding(11).background(Color.side, in: RoundedRectangle(cornerRadius: 8))
        HStack {
          Text(tr("仅本次运行保留，不会自动发送。", "Kept until you quit. Never sent automatically.")).font(
            .system(size: 12)
          ).foregroundStyle(Color.muted)
          Spacer()
          Action("text.alignleft", tr("预览和编辑", "Preview & edit"), true) {
            draft = handoff(m.clips, m.goal)
            editing = true
          }
        }
      }
    }.padding(26).frame(width: 580).background(Color.white)
  }
}
