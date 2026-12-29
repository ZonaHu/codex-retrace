# Retrace for macOS

[English demo](https://zonahu.github.io/codex-retrace/en/#example) · [Download v3.0.0](https://github.com/ZonaHu/codex-retrace/releases/tag/v3.0.0) · [简体中文](docs/README.zh-CN.md) · [MIT](LICENSE)

**What changed after the tests passed?** Retrace puts local Claude Code and Codex sessions, patches and test runs on one timeline per working directory. Use it with either tool or both. It runs offline without a plug-in, account or API key.

| Time | Example from a single working directory |
| --- | --- |
| 19:59 | Codex edits line 42 of `MapCache.swift`. |
| 20:03 | `swift test` exits successfully. |
| 20:13 | Claude Code edits the same line. |

There are two things to check. Does the second edit preserve the first fix? Does the new code still pass? [Simulate a rerun](https://zonahu.github.io/codex-retrace/en/#example) to see why a passing test leaves the first question open.

**Apple Silicon · macOS 14+ · Simplified Chinese interface.** The English demo runs in your browser without installing the app.

**Trying it on your own repo?** Press **⌘1**, select a folder, open **测试** (Tests), and compare the last test with the edits that followed. [Tell us about one useful or noisy alert](https://github.com/ZonaHu/codex-retrace/issues/1) without sharing code or logs. If Retrace helped you catch a change, consider starring the project on GitHub.

![Retrace showing the two edits and the test result in a fictional project](docs/board.png)

## Install or upgrade

1. Copy any unsaved drafts and quit the previous version. Your existing agent history stays in place.
2. Download the [arm64 ZIP](https://github.com/ZonaHu/codex-retrace/releases/download/v3.0.0/Retrace-3.0.0-macOS-arm64.zip) and [SHA256SUMS](https://github.com/ZonaHu/codex-retrace/releases/download/v3.0.0/SHA256SUMS) into the same folder. Run `shasum -a 256 -c SHA256SUMS` there.
3. Unzip and drag **回线.app** to Applications. Complete a local session in either tool, then open Retrace. Press **⌘1** for the board and **⌘R** to refresh.

The download is ad hoc signed. Apple has not notarized it, so macOS may block it.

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

## A quick guide to the Chinese interface

| Goal | Control | What to look for |
| --- | --- | --- |
| Catch up after a break | 离开之后 | Questions, failures and edits since your bookmark or last visit. Choose 近 24 小时 for the past day. |
| Compare edits | 共改 | Overlapping lines, possible reversions and links back to each session. |
| Check a test result | 测试 | Writes during and after a run. Copy a rerun request to use in your own tool. |
| Check changes outside the log | 磁盘 | Select a folder to inspect file times. Scan again to compare content digests with the initial snapshot. |
| Prepare a pull request | PR 清单 | Edit a Markdown checklist. Review the relative filenames before sharing. |
| Hand work to another session | 交接 | Select the sessions and recipient tool. Check the excerpts and paths before copying. |

The board shows the last seven days of active, unarchived main sessions. Choose 双端 to see directories shared by both tools. Use 记住进度 to bookmark a directory and 有更新 to find later activity. 已核对 dismisses a finding and can be undone. The visible board refreshes about every 20 seconds.

**⌘K** searches local sessions, answers, pinyin titles and paths. Return opens Codex or copies a Claude Code resume command. Drop a file onto the window to find recorded writes, workspace outputs or filename matches. Use ⊕ to collect excerpts. Control Option Space toggles the window when available.

## FAQ

**Does Retrace run agents or tests?**

No. Use your existing tools. The app reads history and prepares editable text for handoffs, retests and PRs. You choose whether to paste it.

**How does it flag overlapping edits?**

共改 replays supported patches and adjusts line positions after insertions or deletions. Exact inverse replacements can indicate a revert. Missing patch data can reduce a finding to a shared path. Separate worktrees stay separate.

**When should I rerun a test?**

测试 groups runs by directory, recorded branch and command. Review writes during and after a successful run. A new run updates only its group. Check the current diff and your CI results. [Synthetic regression cases](Tests/ReviewTests.swift) demonstrate the boundaries.

## Evidence and privacy

Codex uses read-only SQLite access to `~/.codex/state_5.sqlite` and optional `thread_history_1.sqlite`. Search includes first user messages and final replies. The board checks at most 160 recent file and command items per eligible session. Output inventory covers visible top-level entries under workspace `outputs/` within `~/Documents/Codex/`. Claude Code reads the last 1.5 MiB of up to 150 main transcripts in `~/.claude/projects/*/*.jsonl`, keeping up to 80 turns per transcript and skipping lines over 768 KiB. Absolute `CODEX_HOME` and `CLAUDE_CONFIG_DIR` overrides are supported.

Findings depend on supported structured tool results and simple foreground test commands. Same-path writes can be intentional. A later write under a test directory may be unrelated. Session status comes from logs. Complex shell actions, manual edits, subagents, unsynced activity and older records may be missed. These signals cannot certify test coverage, process liveness or actual merge conflicts.

Optional disk checks read source and configuration files under a folder you select. Retrace compares SHA-256 digests for up to 4,000 files of up to 2 MB each, 128 MB total. It skips hidden files, symbolic links and common build and dependency folders. Clear the in-memory snapshots manually or quit. File times cannot reconstruct a tested revision.

No networking or API keys. In-memory indexes exclude reasoning and raw tool output from search. Preferences retain stars, last opened ID, window placement, checkpoint times and hashed workspace and finding identifiers. Check excerpts for private text and paths before copying. This independent project is unaffiliated with OpenAI or Anthropic. See [Contributing](CONTRIBUTING.md).
