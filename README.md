# GAG Developer Toolkit

A collection of Lua event-inspection scripts and small developer utilities for researching and testing Grow a Garden (GAG)-related game systems.

> **Important:** This repository is a development/research toolkit, not an official Grow a Garden product. Use scripts only where you have permission. Read-only inspectors are intended to observe client-visible state; they do not prove server-side eligibility or acceptance.

## Repository contents

### Main hub
- `Gag. Lua` — primary Lua hub source. Contains the current UI and existing hub features. Review the source before making changes; preserve working features when updating it.

### Event and UI inspection scripts
- `ChristmasEventScanner.lua` and `ChristmasEventScanner_v3.lua` — Christmas-event inspection utilities.
- `CandyCaneChaseResearch.lua` — standalone read-only Candy Cane rain/progress monitor and Workspace candidate scanner.
- `CandyCaneChase_RESEARCH.md` — verified capture protocol, measurements, Auto Chase Beta behavior, and remaining discovery work.
- `CandyCaneChaseResearch.lua` — read-only Candy Cane rain/progress monitor and Workspace candidate scanner; does not move the player or call collection remotes.
- `GAGWeeklyEventScanner.lua` — weekly-event and mission inspection.
- `UniversalEventMissionScanner.lua` — general event/mission UI inspection.
- `NaughtyOrNiceEventScanner.lua` — Naughty or Nice event inspection.
- `NaughtyOrNiceDataTracker.lua` — visible event-data tracking.
- `TinselTheElfGameScanner.lua` — Tinsel event inspection.
- `GAGReadOnlyExplorer.lua` — read-only exploration of client-visible game objects.

### Developer utilities
- `developer-toolkit/gag_toolkit.py` — Python helper toolkit. Designed to use Python's standard library.
- `skills/` — project-specific workflow and research notes.

## Current development notes

- The primary hub source is `Gag. Lua`.
- Christmas/Tinsel and the Christmas Tree (Wonder Water) event are separate systems; do not assume their inventory, eligibility, or submission flows are interchangeable.
- The Wonder Water investigation identified client references to `ChristmasTree_SubmitAll` and `ChristmasTree_SubmitHeld`. A client-side remote reference alone does not establish server-side requirements or successful submission.
- The Wonder Water inventory monitor is diagnostic and read-only. A monitor marked **OFF** is disabled; it does not mean an event submission failed.
- Existing Tinsel behavior should be preserved unless a change is specifically requested and verified.

## Development workflow

1. Inspect the current source and repository state.
2. Write a small implementation plan before changing behavior.
3. Make focused changes and avoid unrelated refactors.
4. Run available static checks and verify the resulting source/commit.
5. Clearly distinguish source-level checks from tests performed inside Roblox.

## Testing and limitations

Static inspection can confirm that code and UI logic are present, but it cannot confirm live server behavior. Test in an authorized environment and verify results in-game. Do not treat captured client calls, visible inventory labels, or local UI state as proof that the server accepted an action.

## Platform notes

The Lua files are intended for a Roblox Lua/Luau environment. The Python helper is intended to run with a standard Python 3 installation; check the individual script's help output and source for exact commands.

## Status

This repository is an evolving project. Features and event layouts may change as the game updates. Check the latest source and commit history before using an older copy.
