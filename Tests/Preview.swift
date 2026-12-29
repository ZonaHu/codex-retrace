import QuickLookUI
import SwiftUI

func examples() -> Library {
  let data = [
    (
      "海岸手记 · 为灯塔设计一条步行路线", "独立会话", "想看日落，又想避开最陡的石阶，应该怎么走？",
      "从旧码头沿着海堤往西走，经过白色船屋后，在岔路口选右边的缓坡。\n\n把最后二十分钟留给灯塔下的观景台。等到灯亮了，再沿原路回到码头。",
      ["灯塔路线.pdf", "日落时刻表.csv", "沿岸风景.png", "步行笔记.md"]
    ),
    ("设计一套潮汐图标", "独立会话", "先画哪几种状态？", "用三条水平线表示水位，先做涨潮和退潮。", ["潮汐图标.zip", "图标说明.md"]),
    ("给地图加一个离线模式", "map-kit", "没有信号时怎么显示地图？", "把最近查看的街区保存在本地。", []),
    ("整理旧书店的手写目录", "papertrail", "整理书架标签", "先按楼层和书架编号分组。", []),
    ("用一周记录一棵树", "field-notes", "从哪个角度拍摄？", "每天从同一扇窗前拍一张。", []),
    ("给鸟鸣录音标注时间", "独立会话", "标记布谷鸟的叫声", "在每段录音的开头标注拍摄时间。", ["清晨的鸟鸣.srt"]),
    ("地图上的饮水点", "map-kit", "加入筛选器", "先按开放时段筛选。", []),
    ("为展览选择标题", "gallery", "用三个字概括展览", "向海去。", []),
    ("编排杂志目录", "papertrail", "校对页码", "图版从第六页开始。", []),
    ("检查展厅动线", "gallery", "入口放哪张画？", "第一幅画选宽幅的海景。", []),
    ("挑选观鸟地点", "field-notes", "附近有什么好去处？", "从河口湿地出发。", []),
  ]
  var stories = [Story]()
  for (i, e) in data.enumerated() {
    let date = Date().addingTimeInterval(TimeInterval(-3900 * i - 420))
    var ts = [Exchange(UUID().uuidString, date, e.2, e.3)]
    if i == 0 {
      ts.append(
        Exchange(
          UUID().uuidString, date.addingTimeInterval(-3000), "这条步道有多长？",
          "从旧码头到灯塔单程两公里，沿途有两处长椅。"))
    }
    let cwd = e.1 == "独立会话" ? home.path + "/Documents/Codex/Example-\(i)" : "/Example/" + e.1
    let fs = e.4.map {
      Product(
        url: URL(fileURLWithPath: cwd + "/outputs/" + $0), date: date, bytes: 482113,
        directory: false)
    }
    stories.append(
      Story(
        id: UUID().uuidString, title: e.0, cwd: cwd, date: date, archived: i > 8, messages: ts,
        files: fs))
  }
  return Library(stories: stories)
}
func verify(_ controller: Controller) {
  setbuf(stdout, nil)
  let m = controller.m
  let w = controller.window!
  controller.setupMenus()
  DispatchQueue.main.asyncAfter(deadline: .now() + 9) { exit(3) }
  m.library = examples()
  m.change(.all)
  precondition(m.hits.count == 11)
  for q in ["haian", "海岸 白色船屋", "石阶", "灯塔路线.pdf", "白色船屋", "潮汐图标"] {
    m.query = q
    m.filter()
    precondition(m.hits.count == 1, q)
  }
  m.query = "xyz_unknown"
  m.filter()
  precondition(m.active == nil)
  m.change(.archived)
  precondition(m.hits.count == 2)
  m.change(.products)
  precondition(m.hits.count == 3)
  m.change(.all)
  let s = m.hits.first!.story
  m.locate(s.files[0].url)
  precondition(m.active?.id == s.id)
  m.query = s.link
  m.filter()
  precondition(m.active?.id == s.id)
  m.change(.starred)
  m.searchWorkspace()
  precondition(m.hits.count == 11)
  m.change(.all)
  m.stars = [s.id, m.hits[2].id]
  let clip = Clip(thread: s, turn: s.messages.first, product: nil)
  m.toggle(clip)
  m.toggle(clip)
  precondition(m.clips.isEmpty)
  let relay = handoff(
    [clip, Clip(thread: m.hits[1].story, turn: nil, product: m.hits[1].story.files.first)], "继续")
  precondition(relay.contains("白色船屋") && relay.contains("潮汐图标.zip"))
  m.toast = ""
  print("fixture tests OK")
  m.shortcut = false
  w.setContentSize(NSSize(width: 1190, height: 770))
  w.orderBack(nil)
  func save(_ name: String) {
    let v = w.contentView!
    v.layoutSubtreeIfNeeded()
    let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds)!
    v.cacheDisplay(in: v.bounds, to: rep)
    let base = Bundle.main.bundleURL.deletingLastPathComponent()
    try! rep.representation(using: .png, properties: [:])!.write(
      to: base.appendingPathComponent(name + ".png"))
  }
  DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) {
    save("sample")
    m.page = .files
    w.setContentSize(NSSize(width: 1020, height: 650))
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
      save("small")
      m.toggle(clip)
      m.panel = .relay
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
        print("sheet displayed:", w.attachedSheet != nil)
        m.panel = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
          print("sheet dismissed:", w.attachedSheet == nil)
          let sample = Bundle.main.url(forResource: "Mark", withExtension: "png")!
          Previewer.shared.show(sample)
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            let panel = QLPreviewPanel.shared()!
            print(
              "preview:", panel.isVisible, panel.dataSource != nil, panel.currentPreviewItem != nil)
            panel.orderOut(nil)
            w.close()
            NSApp.terminate(nil)
          }
        }
      }
    }
  }
}
