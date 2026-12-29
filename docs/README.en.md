# Retrace · 回线

[简体中文](../README.md) · [Releases](https://github.com/ZonaHu/codex-retrace/releases/latest) · [MIT](../LICENSE)

Find a local Codex thread by dropping a file, searching a phrase from an answer, or pasting a thread link. Collect excerpts from multiple conversations into a handoff you can edit before copying. The macOS UI is in Simplified Chinese. Search supports English, Chinese and pinyin for titles.

![Retrace displaying fictional lighthouse project data](preview.png)

## Get started

Requires Apple Silicon, macOS 14 or later and a local Codex history. The downloadable app is ad hoc signed and has no Apple notarization. macOS may block it. To build locally with Xcode and the macOS SDK, run

```sh
git clone https://github.com/ZonaHu/codex-retrace.git
cd codex-retrace
bash test.sh
bash build.sh
open .build/回线.app
```

Press **Command K** to search across workspaces, then use the arrow keys and Return to open a thread. **Command R** refreshes the index. **Control Option Space** toggles the window when the shortcut is available. **Command Q** quits and clears the handoff.

Drop a file to find its workspace. Retrace tries the original path first, then searches by name. Threads can share a directory, so a match does not establish authorship. Use ⊕ to collect turns or file paths. Open **接力笺** to preview and edit the handoff. Review private text and paths before copying. Retrace never sends the draft.

## Data boundaries

Retrace makes no network requests. It reads the local Codex index in SQLite read-only mode and keeps search data in memory. The expected files are `~/.codex/state_5.sqlite` and optionally `thread_history_1.sqlite`. An absolute `CODEX_HOME` in the process environment overrides the directory. These internal formats may change. Missing history limits results to available metadata and introductory text.

Search covers the first user message and final reply of each indexed turn. Tool logs and unsynced cloud threads are excluded. File discovery lists visible, non-symlink entries directly inside a workspace’s `outputs/` under `~/Documents/Codex/`. File contents are not indexed. The system handles Quick Look and the clipboard. Codex handles thread links. Preferences retain starred IDs, the last opened thread ID and window placement.

Independent community project, unaffiliated with OpenAI. See [Contributing](../CONTRIBUTING.md) for the test and preview workflow.
