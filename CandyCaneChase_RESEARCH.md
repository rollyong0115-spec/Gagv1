# Candy Cane Chase — capture analysis and development notes

## Status

The current GAG hub includes a **read-only Candy Cane Chase monitor** in the Events page. The separate `CandyCaneChaseResearch.lua` file is a standalone read-only research scanner.

No automated movement, teleport, direct collection request, or reward claim was added. The supplied captures do not contain the Candy Cane world-object positions or the game's proximity interaction logic, so an Auto Chase implementation would otherwise be guesswork.

## Source captures rechecked

- `2026-12-20T17_48_36Z.txt` (6.8 MB): no `CandyCaneChase`, `RainStarted`, `RainCollected`, or Candy Cane notification entries were found. It is not the useful capture for this feature.
- `2026-12-20T17_59_53Z.log.txt` (7.7 MB): contains the Candy Cane Chase event activity described below.

## Confirmed client-visible event flow

All names and values below are copied from the 2026-12-20 capture; they are evidence of what that client session observed, not a guarantee that a future game version will behave identically.

| Component | Captured behavior |
|---|---|
| `ReplicatedStorage.GameEvents.Events.Christmas2026Event.CandyCaneChase.Effect` | RemoteEvent. Received `RainStarted` with `{ Id = "R41_1797715800" }`, then later `Rewarded` with a reward payload. |
| `...CandyCaneChase.Collect` | RemoteEvent. Captured outgoing client calls had two arguments: the live rain ID and an integer index. |
| `...CandyCaneChase.Claim` | RemoteFunction. A no-argument invocation was observed, and its captured response reported `Success = true`, `Claims = 1`, `Count = 28`, and a `Christmas Kitsune Chest` reward (Seed Pack, quantity 1). |
| `ReplicatedStorage.GameEvents.DataStream` | RemoteEvent. `UpdateData` entries exposed `ROOT/Christmas2026Event/CandyCaneChase/CandyCanes`, `.../RainCollected`, `.../RainId`, and `.../RewardsClaimed`. |
| `ReplicatedStorage.GameEvents.Notification` | Reported “It's raining Candy Canes! Collect them before they melt away!”, a 50-Candy-Canes reward prompt, and later “The Candy Canes stopped falling... grab the last ones!” |

### Measurements in this one session

- The `RainStarted` event supplied rain ID `R41_1797715800`.
- 65 outgoing `Collect` calls were captured for that same ID. The integer argument values were a permutation of 1 through 65, with each value appearing once in the capture.
- The visible profile updates advanced `RainCollected` from 1 through 65. During those updates, `CandyCanes` was observed from 14 through 78.
- The “50 Candy Canes” notification asked the player to talk to the Christmas Kitsune for a chest.
- The captured `Claim` response reported a successful chest claim. A nearby profile update showed `RewardsClaimed = 9`; this is recorded as a raw observed value and its exact counter semantics are not inferred here.
- The later `Rewarded` effect named a Christmas Kitsune Chest.

## What the captures do not prove

- Neither capture includes a Candy Cane collectible's Workspace path, model name, CFrame, or position.
- They do not show a ProximityPrompt, ClickDetector, touch part, or other world interaction that explains how a collectible becomes eligible.
- The `Collect` call shape is captured client traffic, not proof that manually replaying it is a supported or valid collection method. The hub intentionally does not replay those calls.
- The `FireDrop` CFrame near the chest reward is the reward drop location, not a Candy Cane spawn location.
- The log contains the “stopped falling” notification rather than a confirmed `RainEnded` Effect event.

## Files and how to use them

- `Gag. Lua`: Events page now has **Candy Cane Chase Monitor**, **SCAN WORLD**, and **COPY REPORT**. The monitor reads the Effect, DataStream, and Notification events; the scan lists Workspace Models/BaseParts whose names contain “Candy” or “Cane”.
- `CandyCaneChaseResearch.lua`: standalone version of the read-only monitor and name-based Workspace scanner.
- This file: capture facts, unknowns, and the next research steps.

Run the monitor while the rain is active. Use **SCAN WORLD** and **COPY REPORT**, then inspect the returned object paths and positions. If the scan finds no name-matched instances, the game may use generic names; that result alone does not establish that the collectibles are absent.

## Next capture needed for an actual chase

A useful next capture must establish the physical target and the normal interaction path:

1. Run the read-only scanner before a rain starts and again while the rain is active.
2. Record newly added Workspace Models/BaseParts around the start of the event, including full paths, classes, and positions.
3. Inspect candidate objects for visible prompts/touch parts and capture the normal in-game interaction that collects one item.
4. Confirm the character can reach the target using ordinary movement and verify the progress counter changes.

Only after the target objects and legitimate interaction behavior are established should an Auto Chase movement implementation be designed. Do not treat a guessed index, stale rain ID, or captured remote call as proof of a collectible's location or eligibility.

## Safety and verification

This branch's Candy Cane additions are read-only diagnostics. They do not move the character, call `Collect`, or invoke `Claim`. Static repository checks can verify the monitor code is present; live object discovery and behavior still require a test in the Roblox experience.