# 更新日志 · Changelog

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
