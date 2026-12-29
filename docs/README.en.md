# Retrace · Local review for Claude Code and Codex on macOS

**Codex finished testing. Claude Code edited line 42 a few minutes later. What still needs a rerun?**

Retrace 3.0 is an open-source Mac app that groups local coding sessions, patches and test runs by working directory. Review possible reversions, overlapping edits and changes after tests. Use either agent or both, without a plug-in, account or API key.

[**Download v3.0.0 for Apple Silicon**](https://github.com/ZonaHu/codex-retrace/releases/download/v3.0.0/Retrace-3.0.0-macOS-arm64.zip) · [Interactive example](https://zonahu.github.io/codex-retrace/en/#example) · [Release notes](https://github.com/ZonaHu/codex-retrace/releases/tag/v3.0.0) · [简体中文](../README.md) · [MIT](../LICENSE)

![Retrace flags overlapping edits to line 42 in MapCache.swift and a write after swift test in a fictional project](board.png)

## Install or upgrade

Requires an Apple Silicon Mac running macOS 14 or later with local history from either tool. The app interface is in Simplified Chinese. Copy any unsaved drafts and quit an older version first. Unzip the download and drag 回线.app to Applications. Press **Command 1** for the board and **Command R** to refresh after your first session.

The distributed build is ad hoc signed and has not been notarized by Apple. macOS may block it. Download `SHA256SUMS` from the [same release](https://github.com/ZonaHu/codex-retrace/releases/tag/v3.0.0) and run `shasum -a 256 -c SHA256SUMS` in the download directory.

<details>
<summary>Build v3.0.0 from source with Xcode and the macOS SDK</summary>

```sh
git clone --branch v3.0.0 https://github.com/ZonaHu/codex-retrace.git
cd codex-retrace
bash test.sh
bash build.sh
open .build/回线.app
```

</details>

## Workflow

- **Command 1** opens the seven-day workspace board. Choose 双端 for shared directories. Mark an individual checkpoint with 记住进度 or use the bookmark icon to remember all directories. 有更新 shows activity since checkpoints. The visible board refreshes about every 20 seconds. Command R forces a refresh.
- Inspect pending findings under 待核对. 已核对 dismisses a particular finding and can be undone. Choose 交接, select sessions and the receiving tool, review related evidence and edit the text before copying. Linked findings may include paths from other sessions. Nothing is automatically sent or executed.
- **Command K** searches local sessions, answers, pinyin titles and paths. Return opens Codex or copies a Claude CLI resume command. Drop a file to find recorded writes, workspace outputs or name matches. Shared directories do not establish authorship. Use ⊕ to collect manual excerpts. Control Option Space toggles the window when available.
- **离开之后** shows updates since a manual bookmark or the last snapshot when leaving the board. Switch to 近 24 小时 for a rolling day. Separate working trees stay separate.
- **磁盘** optionally reads common source and config files only under a folder you select. Compare modification times against logged runs. Rescan to compare SHA-256 digests with the first scan. Memory only, up to 4,000 files of up to 2 MB each, 128 MB total. Hidden files, symlinks and common build and dependency folders are skipped. File times are hints and cannot reconstruct a tested revision. Clear snapshots explicitly or quit.
- **PR 清单** previews editable Markdown with relative names and any on-demand scan results. Check filenames before sharing.

## FAQ

**Does Retrace run agents or tests?**

No. Use your existing tools. The app reads history and prepares editable text for handoffs, retests and PRs. You choose whether to paste it.

**How does it flag overlapping edits?**

共改 replays supported patches and adjusts line positions after insertions or deletions. Exact inverse replacements can indicate a revert. Missing patch data can reduce a finding to a shared path. Separate worktrees stay separate.

**When should I rerun a test?**

测试 groups runs by directory, recorded branch and command. Review writes during and after a successful run. A new run updates only its group. Check the current diff and your CI results. [Synthetic regression cases](../Tests/ReviewTests.swift) demonstrate the boundaries.

## Scope

Codex uses read-only SQLite access to `~/.codex/state_5.sqlite` and optional `thread_history_1.sqlite`. Search includes first user messages and final replies. The board checks at most 160 recent file and command items per eligible session. Output inventory covers visible top-level entries under workspace `outputs/` within `~/Documents/Codex/`. Claude Code reads the last 1.5 MiB of up to 150 main transcripts in `~/.claude/projects/*/*.jsonl`, keeping up to 80 turns per transcript and skipping lines over 768 KiB. Absolute `CODEX_HOME` and `CLAUDE_CONFIG_DIR` overrides are supported.

Findings depend on supported structured tool results and simple foreground test commands. Same-path writes can be intentional. A later write under a test directory may be unrelated. Session status comes from logs. Complex shell actions, manual edits, subagents, unsynced activity and older records may be missed. These signals cannot certify test coverage, process liveness or actual merge conflicts.

No networking or API keys. In-memory indexes exclude reasoning and raw tool output from search. Preferences retain stars, last opened ID, window placement, checkpoint times and hashed workspace and finding identifiers. Check excerpts for private text and paths before copying. This independent project is unaffiliated with OpenAI or Anthropic. See [Contributing](../CONTRIBUTING.md).
