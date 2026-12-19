# GAG Developer Toolkit (Android-first)

Version 0.1.0 — Python standard library only.

A small, read-only toolkit for maintaining the GAG project from Android/Termux. It borrows useful software-architecture ideas from projects such as Infinite Yield (clear command routing, modular features, and repeatable maintenance), without copying exploit commands or providing executor-specific gameplay automation.

## What it does

- **Luau/Lua Inspector:** fingerprints a local source file and counts review-worthy text signatures.
- **Snapshots & comparison:** detects whether a local script changed since a saved snapshot.
- **Public GitHub Update Watcher:** checks the latest commit on a public repository/branch and remembers the last checked SHA.
- **Event Report Summarizer:** organizes text exported from the existing read-only GAG event scanner into event candidates, objectives, shop/stock notes, timers, and progress.

## What it does not do

- It does not execute Lua/Luau or deobfuscate protected code.
- It does not attach to Roblox, read process memory, inspect private game data, or bypass access controls.
- It does not fire/invoke remotes, purchase, collect, submit, or alter game state.
- The GitHub watcher tracks public repository commits, **not** private/unreleased Grow a Garden updates.
- Event report results are heuristic summaries of text you export from a scanner. Confirm findings in-game.

## Android / Termux setup

Install Python in Termux:

```bash
pkg update && pkg upgrade -y
pkg install python git -y
```

Clone your repository (or pull the latest changes):

```bash
git clone https://github.com/rollyong0115-spec/Gagv1.git
cd Gagv1
```

If already cloned:

```bash
cd Gagv1
git pull
```

Run the toolkit:

```bash
python developer-toolkit/gag_toolkit.py --help
```

## Commands

### 1. Inspect a local script (static only)

```bash
python developer-toolkit/gag_toolkit.py inspect "Gag. Lua" --output gag-source-report.json
```

### 2. Save a baseline snapshot

```bash
python developer-toolkit/gag_toolkit.py snapshot "Gag. Lua" --output snapshots/gag-main.json
```

After editing or pulling an update:

```bash
python developer-toolkit/gag_toolkit.py compare snapshots/gag-main.json "Gag. Lua"
```

### 3. Watch public GitHub commits

Example: check our own GAG repository:

```bash
python developer-toolkit/gag_toolkit.py watch rollyong0115-spec/Gagv1 --branch main --state snapshots/gag-watch.json
```

Run the same command again later. It reports whether the latest public commit changed since the previous check. It uses the public GitHub API and requires an internet connection.

### 4. Summarize an exported event scan

Save/copy the read-only event scanner's text output into a file, for example `event-scan.txt`, then run:

```bash
python developer-toolkit/gag_toolkit.py event-report event-scan.txt
```

The report groups lines that look like active event candidates, hidden/uncertain panels, missions, shop/stock, and progress/timers. It cannot independently confirm that an event is active.

### 5. GAG Explorer Lite (read-only in-game UI hierarchy)

The separate `GAGReadOnlyExplorer.lua` file provides a small Dex-inspired browser for UI objects exposed under your own `LocalPlayer.PlayerGui`. It can filter by object name, class, path, or visible text and reports whether UI elements are visible or hidden.

Open the file from the repository and run it in an authorized test session. Open the event panel first, then try filters such as `christmas`, `event`, `seed`, `pet`, or a rumored item name. Review the report as clues, not proof of unreleased content.

**Scope and safety:** this is not a full Dex replacement. It does not inspect `CoreGui`, other players, scripts, remotes, server-only data, or hidden server assets. It does not edit properties, execute code from the game, call HTTP, or change gameplay state. It only lists UI objects exposed under your own `PlayerGui`. A missing result does not prove content is absent.

## Suggested workflow

1. Pull the latest repository changes.
2. Run `inspect` on scripts before editing.
3. Save a baseline with `snapshot`.
4. Use the existing read-only in-game event scanner to inspect visible event UI.
5. Export its report and summarize it with `event-report`.
6. After changing code, run `compare` and test your own game code in an authorized Roblox Studio project.
7. Commit changes only after reviewing the diff.

## Current limitations / next phases

This is the first foundation release. It does not yet include a persistent dashboard, scheduled background polling, automatic event discovery, or automated Luau type-checking. Those should be added only after the basic commands are tested on your Android device.

For deeper Luau linting/type checking, the official Luau CLI includes `luau-analyze`; see https://luau.org/getting-started/. Roblox Studio also provides static analysis and debugging tools, but Studio is not available on Android: https://create.roblox.com/docs/studio/debugging.
