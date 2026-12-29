# Changelog · 更新日志

## v3.2.0 — 2026-12-29

Find the conversation you want with **⌘K**. Click once to preview it, then double-click or press **Return** to resume that exact session.

### ✨ Highlights

- **Claude Code** opens in Terminal in the original working folder with the saved session ID.
- **Codex** opens the thread in the desktop app first. If macOS cannot open the link, Retrace tries the Codex CLI. If the app opens without the thread, right-click and choose **Resume Codex in Terminal**.
- **Right-click** to copy a resume command or session ID. Resuming sends no prompt and leaves your clipboard alone.

Terminal resume requires the corresponding CLI and the original folder. Copy temporary drafts before quitting the old app. Open the DMG and drag Retrace to Applications. Requires Apple Silicon and macOS 14 or later. The app is ad hoc signed and has not been notarized by Apple.

### 简体中文

按 **⌘K** 搜索。单击预览，双击或按 **回车** 续接原会话。Claude Code 在原目录打开终端，Codex 优先打开桌面端。系统打不开链接时自动尝试命令行。若桌面端打开后没有跳到目标会话，右键选「在终端续接 Codex」。右键也可复制续接命令或会话 ID。直接续接不发送新消息，不改剪贴板。

终端续接需要对应的 CLI 和原工作目录。升级前请复制临时草稿并退出旧版，打开 DMG 后将回线拖入「应用程序」。支持 Apple 芯片和 macOS 14 及以上版本。预编译版采用临时签名，未经 Apple 公证。

[Full changelog](https://github.com/ZonaHu/codex-retrace/compare/v3.1.0...v3.2.0)

## v3.1.0 — 2026-12-29

Retrace now supports English and Simplified Chinese. Download the DMG, drag the app onto Applications and open it from there. If you're upgrading, copy any drafts you want to keep before quitting the old app.

### ✨ Highlights

- **Language** follows your Mac by default. To switch, choose **Language / 语言** in the app menu, then quit and reopen Retrace. Menus, alerts, handoffs and PR checklists use your choice. Original conversations and filenames stay unchanged.
- **Installation** now includes a drag-and-drop DMG and a [local build and install command](https://github.com/ZonaHu/codex-retrace/tree/v3.1.0#install-from-source).
- **First session** guidance helps you get started with either Claude Code or Codex. Press **⌘1** for the board and **⌘R** to refresh.

Requires an Apple Silicon Mac running macOS 14 or later. The prebuilt app is ad hoc signed and has not been notarized by Apple. macOS may block it. To verify the disk image, download SHA256SUMS into the same folder and run `shasum -a 256 -c SHA256SUMS`.

### 简体中文

回线新增中英文界面，默认跟随系统。可在应用菜单「Language / 语言」中切换，退出并重新打开后生效。升级前请先复制需要保留的临时草稿并退出旧版。

打开 DMG，将回线拖入「应用程序」，也可[从源码安装](https://github.com/ZonaHu/codex-retrace/blob/v3.1.0/docs/README.zh-CN.md)。需要 Apple 芯片和 macOS 14 及以上版本。预编译版采用临时签名，未经 Apple 公证，macOS 可能阻止打开。

[Full changelog](https://github.com/ZonaHu/codex-retrace/compare/v3.0.0...v3.1.0)

## v3.0.0 — 2026-12-29

Codex finished testing. Ten minutes later, Claude Code changed the same line. Retrace 3.0 shows both edits alongside the test run so you can decide what to review and rerun.

[Try the English demo](https://zonahu.github.io/codex-retrace/en/#example) · [Read the guide](https://github.com/ZonaHu/codex-retrace#readme) · [简体中文](https://github.com/ZonaHu/codex-retrace/blob/main/docs/README.zh-CN.md)

### What changed

- Compare line ranges across supported patches and spot possible reversions.
- Review writes during a test separately from changes after it finished. Reruns update the matching directory, branch and command.
- Catch up across folders, compare two manual disk snapshots and prepare an editable Markdown checklist for your PR.

Retrace runs offline. The app reads local records and never runs tests for you. Missing events can hide changes, and overlapping edits can be intentional.

### Install or upgrade

**Apple Silicon · macOS 14 or later · Simplified Chinese UI.** Copy unsaved drafts and quit the old version. Download the [ZIP](https://github.com/ZonaHu/codex-retrace/releases/download/v3.0.0/Retrace-3.0.0-macOS-arm64.zip) and [SHA256SUMS](https://github.com/ZonaHu/codex-retrace/releases/download/v3.0.0/SHA256SUMS). Run `shasum -a 256 -c SHA256SUMS` in the download folder, unzip and drag 回线.app to Applications.

This build is ad hoc signed. Apple has not notarized it and macOS may block it. [Build from source](https://github.com/ZonaHu/codex-retrace#install-or-upgrade).

### 简体中文

Codex 跑完测试，Claude Code 又改了同一行。回线 3.0 把补丁、测试和后续写入按时间排在一起，方便你在提交前决定先检查哪里、重跑哪些测试。

### ✨ 这次更新

- **行段核对** · 回放可识别的补丁，区分行段重叠、疑似回退和只有路径的共同修改。两段已知改动互不重叠时，仍可在「共改」里回看。
- **测试与复测** · 分开显示执行期间和成功退出后的写入，保留同组复测历史。可以复制复测请求，由你决定在哪里运行。
- **离开之后** · 按上次进度或近 24 小时回看多个目录，先处理待答会话、失败记录和新增提醒。

### 🔍 提交前再看一眼

按需选择项目目录，比较文件修改时间和两次手动快照的内容摘要。用「PR 清单」生成可编辑的 Markdown，复制前请检查相对文件名。回线不会自动执行测试或发布清单。

应用在本机运行，无需账号或 API 密钥。提醒依赖可见记录，不能判定实际合并冲突或证明测试覆盖。不同工作树分别显示。

### 📦 安装与升级

支持 Apple Silicon Mac，需 macOS 14 或更新版本，界面为简体中文。先复制要保留的临时草稿并退出旧版，再下载 [Retrace-3.0.0-macOS-arm64.zip](https://github.com/ZonaHu/codex-retrace/releases/download/v3.0.0/Retrace-3.0.0-macOS-arm64.zip)，解压后将「回线.app」拖入「应用程序」。无需迁移会话。

应用采用临时签名，未经 Apple 公证，macOS 可能阻止打开。将 [SHA256SUMS](https://github.com/ZonaHu/codex-retrace/releases/download/v3.0.0/SHA256SUMS) 放到压缩包所在目录，运行 `shasum -a 256 -c SHA256SUMS` 校验。也可[从源码构建](https://github.com/ZonaHu/codex-retrace/tree/v3.0.0#安装与升级)。

[试试交互示例](https://zonahu.github.io/codex-retrace/#example) · [English demo](https://zonahu.github.io/codex-retrace/en/#example) · [English guide](https://github.com/ZonaHu/codex-retrace/blob/v3.0.0/docs/README.en.md) · [完整变更](https://github.com/ZonaHu/codex-retrace/compare/v2.0.0...v3.0.0)

## v2.0.0 — 2026-12-29

回线 2.0 把 Claude Code 和 Codex 的本地记录放进同一张协作台。切回项目时，你可以先看离开后有哪些变化，再决定要重跑哪些测试、把哪段工作交给谁。

### ✨ 这次更新

- **双端协作台** 按完整工作目录归组近 7 天的主会话。点「记住进度」，回来后用「有更新」筛选新增活动。
- **待核对** 标出共同写入、测试命令失败和测试后的新改动。点开时间行查看来源，核对后可收起提醒。
- **跨工具交接** 选择会话和接手工具，编辑最近问答、操作路径和关联提醒，再手动复制。支持搜索两端的历史记录和拖入文件反查。

提醒依据本机可识别的日志生成。共同写入未必冲突，测试目录中的后续修改也未必影响测试结果。回线不会自动执行命令或发送交接内容。

### 📦 安装与升级

适用于 Apple Silicon Mac 和 macOS 14 及以上版本。请下载 [Retrace-2.0.0-macOS-arm64.zip](https://github.com/ZonaHu/codex-retrace/releases/download/v2.0.0/Retrace-2.0.0-macOS-arm64.zip)，解压后拖进「应用程序」。升级前先复制要保留的接力笺并退出 1.0，无需迁移历史记录。应用采用本地临时签名，未经 Apple 公证。

将 [SHA256SUMS](https://github.com/ZonaHu/codex-retrace/releases/download/v2.0.0/SHA256SUMS) 与压缩包放在同一目录，运行 `shasum -a 256 -c SHA256SUMS` 即可校验。

[English installation guide](https://github.com/ZonaHu/codex-retrace/blob/v2.0.0/docs/README.en.md) · [完整变更 / Full changelog](https://github.com/ZonaHu/codex-retrace/compare/v1.0.0...v2.0.0)

## [v1.0.0](https://github.com/ZonaHu/codex-retrace/releases/tag/v1.0.0)

首个公开版本，提供本机 Codex 对话搜索、成果反查和接力笺。
