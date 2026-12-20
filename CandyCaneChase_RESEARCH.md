# Candy Cane Chase — capture analysis and Auto Chase Beta

## Current implementation

The GAG hub now includes a **movement-based Auto Chase (BETA)** on the Events page, alongside a read-only event monitor.

The Auto Chase toggle:
- Stays OFF until manually enabled.
- Waits for the live Candy Cane rain signal.
- Searches Workspace for physical Models/BaseParts with `Candy` or `Cane` in their names.
- Picks the nearest candidate within 900 studs and walks toward its horizontal position with the normal `Humanoid:MoveTo` movement API.
- If a candidate contains a `ProximityPrompt`, it attempts the prompt's normal hold interaction when close enough.
- Watches the live `RainCollected` counter; when progress changes, it drops the previous target and looks for the next one.
- Stops moving when the rain ends, the toggle is turned OFF, or the hub is closed.
- Does **not** call the `CandyCaneChase.Collect` remote or the `Claim` RemoteFunction.

This is an initial Beta, not a confirmed working chase on the live map. It can only find objects whose names contain `Candy` or `Cane`. If the game uses generic instance names, it will report no targets; use **SCAN WORLD** and **COPY REPORT** to gather more evidence.

## Source captures rechecked

- `2026-12-20T17_48_36Z.txt` (6.8 MB): no `CandyCaneChase`, `RainStarted`, `RainCollected`, or Candy Cane notification entries were found. It is not the useful capture for this feature.
- `2026-12-20T17_59_53Z.log.txt` (7.7 MB): contains the Candy Cane Chase event activity described below.

## Confirmed client-visible event flow

All names and values below are copied from the 2026-12-20 capture; they describe the observed session, not a guarantee that a future game version behaves identically.

| Component | Captured behavior |
|---|---|
| `ReplicatedStorage.GameEvents.Events.Christmas2026Event.CandyCaneChase.Effect` | RemoteEvent. Received `RainStarted` with `{ Id = "R41_1797715800" }`, then later `Rewarded`. |
| `...CandyCaneChase.Collect` | RemoteEvent. Captured outgoing client calls had two arguments: the live rain ID and an integer index. |
| `...CandyCaneChase.Claim` | RemoteFunction. A no-argument invocation was observed. Its captured response reported `Success = true`, `Claims = 1`, `Count = 28`, and a `Christmas Kitsune Chest` reward. |
| `ReplicatedStorage.GameEvents.DataStream` | RemoteEvent. `UpdateData` entries exposed `ROOT/Christmas2026Event/CandyCaneChase/CandyCanes`, `.../RainCollected`, `.../RainId`, and `.../RewardsClaimed`. |
| `ReplicatedStorage.GameEvents.Notification` | Reported the start of Candy Cane rain, a 50-Candy-Canes reward prompt, and later “The Candy Canes stopped falling... grab the last ones!” |

### Measurements in the captured session

- The `RainStarted` effect supplied rain ID `R41_1797715800`.
- Exactly 65 outgoing `Collect` calls were present for that ID.
- The integer arguments were a permutation of 1 through 65: all 65 values appeared once, with no missing or repeated index.
- Visible profile updates advanced `RainCollected` to 65. `CandyCanes` was observed increasing from 14 through 78.
- The “50 Candy Canes” notification asked the player to talk to the Christmas Kitsune for a chest.
- The captured `Claim` response reported success and a Christmas Kitsune Chest reward.
- A later `Rewarded` effect named a Christmas Kitsune Chest.

These facts describe a single captured session. They do not justify hardcoding that rain ID, index range, or any current-world target.

## What is still unknown

- Neither capture identifies a Candy Cane collectible's Workspace path, model name, CFrame, or position.
- Neither capture shows whether a Candy Cane is collected by touch, a ProximityPrompt, or another normal client interaction.
- The captured `Collect` call is evidence of client traffic, not proof that manually replaying it is the correct game mechanic. The Auto Chase deliberately does not replay it.
- The nearby `FireDrop` CFrame belongs to the Christmas Kitsune Chest reward drop, not a Candy Cane spawn.
- The log contains the “stopped falling” notification rather than a clearly named `RainEnded` effect.

## How to use the hub

1. Run the latest `Gag. Lua` on the research branch.
2. Open **Events**.
3. Enable **Candy Cane Chase Monitor** to display the rain ID and progress.
4. During a rain, enable **Auto Chase Candy Canes (BETA)**.
5. Watch the chase status. It will show the selected target and distance, or explain that no Candy/Cane-named target was found.
6. Use **SCAN WORLD** and **COPY REPORT** if it cannot find targets, then share that report so the target matcher can be adapted to the actual object hierarchy.

The standalone `CandyCaneChaseResearch.lua` remains read-only and can be run separately to inspect candidates.

## Verification boundary

Static repository checks can verify that the toggle, movement worker, progress listener, rain-state handling, and stop/cleanup logic are present. They cannot establish that the live experience names its spawned candy objects with `Candy` or `Cane`, that objects are reachable, or that a particular prompt/touch is the correct pickup interaction. The first live test should use a small number of targets and confirm that the visible `RainCollected` counter increases as the character reaches them.
