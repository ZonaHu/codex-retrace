# Retrace for macOS

[English demo](https://zonahu.github.io/codex-retrace/en/#example) · [**Download for Mac · DMG**](https://github.com/ZonaHu/codex-retrace/releases/download/v3.2.0/Retrace-3.2.0-macOS-arm64.dmg) · [简体中文](docs/README.zh-CN.md) · [MIT](LICENSE)

**What changed after the tests passed?** Retrace puts local Claude Code and Codex sessions, patches and test runs on one timeline per working directory. Use it with either tool or both. It runs offline without a plug-in, account or API key.

**New in 3.2** · Press **⌘K** to search across both tools. Click to preview, then double-click or press **Return** to resume the original conversation.

| Time | Example from a single working directory |
| --- | --- |
| 19:59 | Codex edits line 42 of `MapCache.swift`. |
| 20:03 | `swift test` exits successfully. |
| 20:13 | Claude Code edits the same line. |

There are two things to check. Does the second edit preserve the first fix? Does the new code still pass? [Simulate a rerun](https://zonahu.github.io/codex-retrace/en/#example) to see why a passing test leaves the first question open.

**Apple Silicon · macOS 14+ · English and Simplified Chinese.** The English demo runs in your browser without installing the app.

**Trying it on your own repo?** Press **⌘1**, select a folder, open **Tests**, and compare the last test with the edits that followed. [Tell us about one useful or noisy alert](https://github.com/ZonaHu/codex-retrace/issues/1) without sharing code or logs. If Retrace helped you catch a change, consider starring the project on GitHub.

![Retrace showing the two edits and the test result in a fictional project](docs/board-en.png)

## Install or upgrade

1. [Download the DMG](https://github.com/ZonaHu/codex-retrace/releases/download/v3.2.0/Retrace-3.2.0-macOS-arm64.dmg). If upgrading, copy any drafts you want to keep and quit the old app.
2. Open the disk image and drag **Retrace** (回线.app) onto **Applications**. Replace the old copy if prompted. Eject the image and open Retrace from Applications.
3. Complete one local session with either tool. Press **⌘1** for the board and **⌘R** to refresh.

**Language** follows your Mac by default. Choose **Retrace → Language / 语言 → English** or **简体中文**, then quit and reopen. Session text and filenames stay in their original language.

The app is ad hoc signed and has not been notarized by Apple. macOS may block the download from opening. To check the file, save [SHA256SUMS](https://github.com/ZonaHu/codex-retrace/releases/download/v3.2.0/SHA256SUMS) beside the DMG and run `shasum -a 256 -c SHA256SUMS` in that folder.

### Install from source

With Git and Xcode or its Command Line Tools installed, review [install.sh](install.sh) and [build.sh](build.sh), then run this in a fresh directory.

```sh
git clone --depth 1 --branch v3.2.0 https://github.com/ZonaHu/codex-retrace.git retrace-3.2 && bash retrace-3.2/install.sh
```

The script builds locally, verifies the signature and opens the installed app. It uses `~/Applications` if `/Applications` is not writable. For upgrades, it reveals the new build in Finder so you can replace the existing copy yourself.

## Quick guide

| Goal | Control | What to look for |
| --- | --- | --- |
| Catch up after a break | Catch up | Questions, failures and edits since your bookmark or last visit. Choose Last 24 hours for the past day. |
| Compare edits | Overlap | Overlapping lines, possible reversions and links back to each session. |
| Check a test result | Tests | Writes during and after a run. Copy a rerun request to use in your own tool. |
| Check changes outside the log | Disk | Select a folder to inspect file times. Scan again to compare content digests with the initial snapshot. |
| Prepare a pull request | PR checklist | Edit a Markdown checklist. Review the relative filenames before sharing. |
| Hand work to another session | Handoff | Select the sessions and recipient tool. Check the excerpts and paths before copying. |

The board shows the last seven days of active, unarchived main sessions. Choose **Both** to see directories shared by both tools. Use **Bookmark** to bookmark a directory and **New** to find later activity. **Mark reviewed** dismisses a finding and can be undone. The visible board refreshes about every 20 seconds.

**⌘K** searches local sessions, answers, pinyin titles and paths. Use ↑ and ↓ to select a session. On the board, Return resumes the latest match in the selected folder. Drop a file onto the window to find recorded writes, workspace outputs or filename matches. Use ⊕ to collect excerpts. Control Option Space toggles the window when available.

## FAQ

**How does resume work?**

- **Claude Code** starts in Terminal with `claude --resume <id>` in the original working folder.
- **Codex** opens the desktop thread first. If macOS cannot open the link, Retrace tries `codex resume <id>` in Terminal. If the desktop app accepts the link but shows the wrong page, right-click the session and select **Resume Codex in Terminal**.
- Both terminal routes need the original folder and an installed CLI. Right-click to copy the command or ID if your CLI is in a custom location.

Retrace creates a private temporary `.command` file for Terminal that removes itself on start. It passes the session ID without a new prompt. The tool you open may use its own network connection and permissions. Handoffs, test requests and PR checklists remain manual.

**How does it flag overlapping edits?**

Overlap replays supported patches and adjusts line positions after insertions or deletions. Exact inverse replacements can indicate a revert. Missing patch data can reduce a finding to a shared path. Separate worktrees stay separate.

**When should I rerun a test?**

The Tests tab groups runs by directory, recorded branch and command. Review writes during and after a successful run. A new run updates only its group. Check the current diff and your CI results. [Synthetic regression cases](Tests/ReviewTests.swift) demonstrate the boundaries.

## Evidence and privacy

Codex uses read-only SQLite access to `~/.codex/state_5.sqlite` and optional `thread_history_1.sqlite`. Search includes first user messages and final replies. The board checks at most 160 recent file and command items per eligible session. Output inventory covers visible top-level entries under workspace `outputs/` within `~/Documents/Codex/`. Claude Code reads the last 1.5 MiB of up to 150 main transcripts in `~/.claude/projects/*/*.jsonl`, keeping up to 80 turns per transcript and skipping lines over 768 KiB. Absolute `CODEX_HOME` and `CLAUDE_CONFIG_DIR` overrides are supported.

Findings depend on supported structured tool results and simple foreground test commands. Same-path writes can be intentional. A later write under a test directory may be unrelated. Session status comes from logs. Complex shell actions, manual edits, subagents, unsynced activity and older records may be missed. These signals cannot certify test coverage, process liveness or actual merge conflicts.

Optional disk checks read source and configuration files under a folder you select. Retrace compares SHA-256 digests for up to 4,000 files of up to 2 MB each, 128 MB total. It skips hidden files, symbolic links and common build and dependency folders. Clear the in-memory snapshots manually or quit. File times cannot reconstruct a tested revision.

No networking or API keys. In-memory indexes exclude reasoning and raw tool output from search. Preferences retain stars, last opened ID, window placement, checkpoint times and hashed workspace and finding identifiers. Check excerpts for private text and paths before copying. This independent project is unaffiliated with OpenAI or Anthropic. See [Contributing](CONTRIBUTING.md).
