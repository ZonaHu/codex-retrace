# 回线 · Retrace

**在 Mac 上接回 Claude Code 和 Codex 的工作。**

[下载 v2.0.0 · Apple Silicon](https://github.com/ZonaHu/codex-retrace/releases/download/v2.0.0/Retrace-2.0.0-macOS-arm64.zip) · [发布说明与校验文件](https://github.com/ZonaHu/codex-retrace/releases/tag/v2.0.0) · [English](docs/README.en.md) · [参与开发](CONTRIBUTING.md) · [MIT](LICENSE)

Codex 刚跑完测试，Claude Code 又改了同一个文件。现在还可以放心合并吗？

回线把两边的会话按工作目录排在一起。你可以看到测试和写入发生的先后顺序，点回原会话核对，再把选中的进度交给另一个工具。**本机只读，回线无需插件、额外账号或 API 密钥。** 只用其中一种工具也可以。

![演示项目中，Codex 运行 swift test 后，Claude Code 又修改了 MapCache.swift](docs/board.png)

## 安装与升级

需要 Apple Silicon Mac、macOS 14 或更高版本，以及 Claude Code 或 Codex 的本地记录。界面为简体中文。

1. 如果从 1.0 升级，请先复制要保留的接力笺，再退出旧版。无需迁移会话。
2. 下载 [Retrace-2.0.0-macOS-arm64.zip](https://github.com/ZonaHu/codex-retrace/releases/download/v2.0.0/Retrace-2.0.0-macOS-arm64.zip)，解压后将「回线.app」拖进「应用程序」。
3. 打开回线，按 **⌘ 1** 进入协作台。刚开始使用时，先在任一工具里完成一轮对话，再按 **⌘ R** 刷新。

预编译版使用本地临时签名，未经 Apple 公证，macOS 可能阻止打开。可从[发布页](https://github.com/ZonaHu/codex-retrace/releases/tag/v2.0.0)下载同目录的 `SHA256SUMS`，在下载目录运行 `shasum -a 256 -c SHA256SUMS` 核对文件。

<details>
<summary>从源码构建 v2.0.0</summary>

需要 Xcode 和 macOS SDK，无第三方 Swift 包。

```sh
git clone --branch v2.0.0 https://github.com/ZonaHu/codex-retrace.git
cd codex-retrace
bash test.sh
bash build.sh
open .build/回线.app
```

</details>

## 试一次交接

1. 按 **⌘ 1** 打开协作台，查看近 7 天未归档的主会话。选择「双端」查看同一目录里两种工具的活动。工作目录按完整路径归组，同名但不同路径的目录分开显示。
2. 离开前点「记住进度」，或点协作台标题旁的书签记住全部目录。回来点「有更新」看新增活动。协作台可见时约每 20 秒刷新一次，**⌘ R** 强制重读。
3. 点「待核对」查看记录。例如 Codex 执行了 `swift test`，Claude Code 随后改了目录里的文件。点击时间行查看来源，右键复制路径。点「已核对」收起这组记录，可撤销。新的操作可再次提醒。
4. 点「交接」选择会话、接手工具，预览并编辑目标、最近问答、操作和相关提醒。关联提醒可能包含其他会话的路径。检查隐私后复制到目标会话。回线不会替你发送、执行命令或更改项目。

## 找回旧会话

- **⌘ K** 搜索两端标题、拼音、工作目录、会话 ID、已记录的写入路径和问答。空格组合关键词。↑ ↓ 切换，回车打开 Codex，或复制 Claude Code 续接命令到终端使用。Claude Code CLI 需单独安装。
- 拖入文件优先查找写入记录，再查 Codex 成果路径，最后按文件名搜索。成果列表仅含 `~/Documents/Codex/` 下各工作目录 `outputs/` 顶层的可见、非符号链接项目。目录命中不能证明作者身份。
- 点 ⊕ 收集跨会话片段，「接力笺」可在复制前编辑。手动摘录最多含每轮 350 字提问和 840 字回复，文件只附路径。退出清空。**⌃ ⌥ 空格** 在快捷键可用时唤起窗口。

## 证据范围与隐私

- **Codex** 只读打开 `~/.codex/state_5.sqlite` 和可选的 `thread_history_1.sqlite`。读常规会话、每轮首条用户消息和最终回复。协作台每个近期会话最多检查最近 160 条文件变更与命令记录。仅计已完成的文件操作和有退出码的受支持测试命令。缺少历史库时仅有部分元数据。支持绝对路径环境变量 `CODEX_HOME`。
- **Claude Code** 读取 `~/.claude/projects/*/*.jsonl`，支持 `CLAUDE_CONFIG_DIR`。取最近 150 份主日志，每份最多末尾 1.5 MiB 和最近 80 轮，跳过单条大于 768 KiB 的记录。通过工具 ID 配对 Edit、Write、MultiEdit、NotebookEdit、前台 Bash 和 AskUserQuestion。工具失败不计为写入。仅保留问答和必要操作信息，不索引思考内容或完整工具输出。
- **启发式提醒** 只反映日志，活动状态不是进程监控。「提问未答」表示没有看到匹配的回答。两个会话写过同一路径未必冲突。测试后同一测试目录下的写入会触发提示，无法判断测试实际覆盖范围。相同目录、命令和兼容分支的后续结果可替代旧记录。只识别部分直接测试命令，如 `npm test`、`swift test`、`pytest`。复杂管道、Shell 写入、手动编辑、云端、子代理和缺失的日志可能被遗漏。没有提醒不代表通过验证。
- **本地数据** 应用不联网，索引在内存中。偏好设置保留星标、上次跳转 ID、窗口位置、阅读时间和经摘要处理的目录及提醒标识。系统负责剪贴板和快速查看。两种工具的内部格式可能变化，请勿上传私人数据库或日志。

独立社区项目，与 OpenAI 和 Anthropic 无隶属关系。
