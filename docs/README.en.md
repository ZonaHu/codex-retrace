# Retrace · 回线

**Pick up where Claude Code and Codex left off on your Mac.**

[Download v2.0.0 for Apple Silicon](https://github.com/ZonaHu/codex-retrace/releases/download/v2.0.0/Retrace-2.0.0-macOS-arm64.zip) · [Release notes and checksums](https://github.com/ZonaHu/codex-retrace/releases/tag/v2.0.0) · [简体中文](../README.md) · [MIT](../LICENSE)

Codex finished a test run. Claude Code then edited the same file. Is the result still meaningful? Retrace groups both tools’ sessions by working directory, shows the order of edits and checks, and links each event to the original conversation. Select the sessions that matter and copy an editable handoff.

![Fictional project showing Claude Code editing MapCache.swift after Codex ran swift test](board.png)

## Install or upgrade

Requires an Apple Silicon Mac running macOS 14 or later with local history from either tool. The app interface is in Simplified Chinese. Retrace runs locally without a plug-in, extra account or API key.

1. If upgrading from 1.0, copy any handoff notes you want to keep and quit the old app. No history migration is needed.
2. Download [the arm64 ZIP](https://github.com/ZonaHu/codex-retrace/releases/download/v2.0.0/Retrace-2.0.0-macOS-arm64.zip), extract it and move `回线.app` into Applications.
3. Open the app and press **Command 1** for the board. If you have no local history yet, finish a conversation in either tool and press **Command R**.

The app is ad hoc signed and has not been notarized by Apple. macOS may block it. To verify the archive, download `SHA256SUMS` from the [same release](https://github.com/ZonaHu/codex-retrace/releases/tag/v2.0.0) and run `shasum -a 256 -c SHA256SUMS` in the download directory.

<details>
<summary>Build v2.0.0 from source with Xcode and the macOS SDK</summary>

```sh
git clone --branch v2.0.0 https://github.com/ZonaHu/codex-retrace.git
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

## Scope

Codex uses read-only SQLite access to `~/.codex/state_5.sqlite` and optional `thread_history_1.sqlite`. Search includes first user messages and final replies. The board checks at most 160 recent file and command items per eligible session. Output inventory covers visible top-level entries under workspace `outputs/` within `~/Documents/Codex/`. Claude Code reads the last 1.5 MiB of up to 150 main transcripts in `~/.claude/projects/*/*.jsonl`, keeping up to 80 turns per transcript and skipping lines over 768 KiB. Absolute `CODEX_HOME` and `CLAUDE_CONFIG_DIR` overrides are supported.

Findings depend on supported structured tool results and simple foreground test commands. Same-path writes can be intentional. A later write under a test directory may be unrelated. Session status comes from logs. Complex shell actions, manual edits, subagents, unsynced activity and older records may be missed. These signals cannot certify test coverage, process liveness or actual merge conflicts.

No networking or API keys. In-memory indexes exclude reasoning and raw tool output from search. Preferences retain stars, last opened ID, window placement, checkpoint times and hashed workspace and finding identifiers. Check excerpts for private text and paths before copying. This independent project is unaffiliated with OpenAI or Anthropic. See [Contributing](../CONTRIBUTING.md).
