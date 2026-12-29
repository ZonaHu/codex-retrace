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
          Text("回线  3.0").font(.title2.bold())
          Text(
            "本机有 \(m.library.stories.count) 个会话，\(m.library.stories.flatMap(\.messages).count) 轮对话，\(m.library.stories.flatMap(\.files).count) 项成果。"
          ).foregroundStyle(Color.muted)
        }
      }
      Hair()
      section(
        "magnifyingglass", "找回一句话",
        "⌘ 1 打开近 7 天的协作台，⌘ K 搜两端会话。回车打开 Codex，或复制 Claude Code 续接命令到终端使用。")
      section(
        "doc.viewfinder", "从文件找回会话",
        "拖入文件优先查写入记录，再查 Codex 成果目录或文件名。同目录不代表同一任务，共同修改也不一定冲突。")
      section(
        "clock.arrow.circlepath", "回来后先看这里",
        "回线会记住离开协作台窗口时的读取时间。手动「记住进度」优先。看共同修改的行段和测试的先后顺序，再预览 PR 清单。")
      section("square.stack.3d.up", "跨会话接力", "「记住进度」标记已读，「交接」附上选中会话和相关提醒。也可以点 ⊕ 手动收集片段。只复制，不自动发送。")
      section(
        "lock.shield", "隐私与范围",
        "默认只读本机会话与成果索引，不联网。「磁盘」需手动选择目录，快照退出即清空。记录可能有遗漏。本机保存进度、核对标记、星标及跳转偏好。"
      )
      Hair()
      HStack {
        Text(m.shortcut ? "⌃ ⌥ 空格唤起  ·  ⌘ R 刷新  ·  ⌘ Q 退出" : "⌘ R 刷新  ·  ⌘ Q 退出").foregroundStyle(
          Color.muted)
        Spacer()
        Action("checkmark", "知道了", true) { m.panel = nil }.keyboardShortcut(.defaultAction)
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
        Text("接力笺").font(.title2.bold())
        Spacer()
        Tool("xmark", "关闭") { m.panel = nil }.keyboardShortcut(.cancelAction)
      }
      if m.clips.isEmpty {
        VStack(spacing: 16) {
          Image(nsImage: mark).resizable().frame(width: 88, height: 88)
          Text("把几段对话，带到同一个新开头。").font(.headline)
          Text("点问答或成果旁的 ⊕ 收集，再来这里整理。").foregroundStyle(Color.muted)
          if let h = m.active {
            Action("plus", "加入当前会话的最近一轮", true) {
              let t = h.story.messages.first { !$0.answer.isEmpty } ?? h.story.messages.first
              m.toggle(Clip(thread: h.story, turn: t, product: nil))
            }
          }
        }.frame(maxWidth: .infinity).frame(height: 310)
      } else if editing {
        Text("可直接修改下方文字。复制前请检查路径和私人信息。").foregroundStyle(Color.muted)
        TextEditor(text: $draft).font(.system(size: 14)).lineSpacing(4).padding(12).overlay(
          RoundedRectangle(cornerRadius: 10).stroke(Color.hair)
        ).frame(height: 335)
        HStack {
          Text("约 \(draft.count) 字").foregroundStyle(Color.muted)
          Spacer()
          Action("chevron.left", "放弃编辑，返回") { editing = false }
          Action("doc.on.doc", "复制接力笺", true) {
            m.copy(draft, "已复制，可粘贴到新会话")
            m.panel = nil
          }.disabled(draft.trim.isEmpty)
        }
      } else {
        Text("已选 \(m.clips.count) 项  ·  每轮最多摘取 350 字提问、840 字回复，文件只附路径。").foregroundStyle(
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
                Tool("minus.circle", "移除") { m.toggle(c) }
              }.padding(9).background(Color.side, in: RoundedRectangle(cornerRadius: 9))
            }
          }
        }.frame(height: 214)
        Text("接下来想做什么？").font(.headline)
        TextField("留空会生成通用接续说明", text: $m.goal, axis: .vertical).lineLimit(2...3).textFieldStyle(
          .plain
        ).padding(11).background(Color.side, in: RoundedRectangle(cornerRadius: 8))
        HStack {
          Text("仅本次运行保留，不会自动发送。").font(.system(size: 12)).foregroundStyle(Color.muted)
          Spacer()
          Action("text.alignleft", "预览和编辑", true) {
            draft = handoff(m.clips, m.goal)
            editing = true
          }
        }
      }
    }.padding(26).frame(width: 580).background(Color.white)
  }
}
