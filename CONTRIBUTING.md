# Contributing to Retrace

Please use synthetic examples in issues, pull requests and screenshots. Omit session IDs, home paths, private prompts, database files and credentials. For a compatibility report, include the macOS version, agent version, expected behavior and a minimal **fictional** reproduction.

## Run checks

Use an Apple Silicon Mac with Xcode. No account or API key is needed for tests.

```sh
bash test.sh
bash build.sh
```

The first command runs headless tests in English and Simplified Chinese against temporary SQLite and JSONL fixtures. The second compiles the release app and verifies its ad hoc signature. Pull requests run the same commands. Keep new database access read-only and add fixtures for missing columns or optional tables. Never migrate the user's database.

Run `bash package.sh` after a release build to create and verify the DMG and SHA256SUMS in `.build/`.

## Project layout

- `Sources/Language.swift` resolves the interface language once per launch. Keep persisted keys independent of localized labels.
- `Sources/Library.swift` reads SQLite, lists files and ranks search results.
- `Sources/Readers.swift`, `Activity.swift` and `Board.swift` load agent records, correlate evidence and render the workspace board.
- `Sources/Patch.swift` replays changed ranges. `Review.swift` groups test evidence and produces catch-up and PR summaries. `DiskReview.swift` and `DiskPanel.swift` support explicit local snapshots. See `Tests/ReviewTests.swift` for synthetic replay and privacy checks.
- `Sources/Model.swift` manages filters, in-memory clips, preferences and app links.
- `Sources/main.swift`, `UI.swift`, `Detail.swift` and `Sheets.swift` implement the Mac app.
- `Tests/ActivityTests.swift` and `Tests/LibraryTests.swift` cover the reader and model. `Tests/Preview.swift` supplies synthetic UI data.
- `Artwork/` contains the original illustration and icon generators. Run `bash Artwork/art.sh` with Python 3 to regenerate the bundled resources.

## Preview with fictional data

On a Mac with a graphical session, run

```sh
bash build.sh preview
.build/RetracePreview.app/Contents/MacOS/Retrace -RetraceLanguage en
.build/RetracePreview.app/Contents/MacOS/Retrace -RetraceLanguage zh-Hans
```

The preview target uses its own bundle identifier, disables library refresh, renders two test windows and exits. Review `.build/board.png` after each run before replacing `docs/board-en.png` or `docs/board.png`. Keep user data and local build output out of Git.
