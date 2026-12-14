---
name: gag-developer
description: Develop, debug, and maintain the Gagv1 Roblox Grow a Garden helper project using careful Luau changes and verified repository context.
---

# GAG Developer Skill

## Purpose
Help maintain the user's Gagv1 project in `rollyong0115-spec/Gagv1`. The main script is `Gag. Lua` (note the space). Work incrementally and preserve existing behavior.

## Start every task
1. Fetch the latest default-branch version of `Gag. Lua` before proposing or making edits.
2. Read the relevant functions and their callers; search for duplicate state, toggle wiring, cooldowns, and background loops.
3. Identify the exact root cause. Do not rewrite a subsystem merely because a symptom appears there.
4. Keep a copy of the current behavior in mind and make the smallest safe change.

## Luau and Roblox practices
- Use idiomatic Luau and preserve the file's existing style.
- Guard optional Instances and remote lookups; use `pcall` only where failure is genuinely expected.
- Avoid tight unbounded loops. Use sensible waits, cooldowns, cancellation checks, and duplicate-request protection.
- Keep UI callbacks, state flags, and worker loops consistent.
- Do not assume client-side success means the server accepted an action.
- Distinguish visible UI state, local inventory snapshots, and server-confirmed state.
- Prefer read-only diagnostics when the source of a bug is uncertain.
- Only automate actions in experiences the user owns or is authorized to test. Do not bypass access controls, anti-cheat, or server-side validation, or build tools for unauthorized remote abuse.

## Gagv1-specific constraints
- Preserve the compact SpeedHub-inspired UI unless the user asks for a redesign.
- Keep the existing sidebar organization and established toggle names unless a change is requested.
- Tinsel / Christmas:
  - Auto Submit Gifts uses a 60-second interval unless the user changes it.
  - Christmas crop selling stays manual; never add automatic selling without explicit approval.
  - The user now wants the broad ripe-crop collector to continue harvesting after SubmitAll, even when the Tinsel gift bar says Complete; stop collection when inventory is full or a genuine safety check blocks it.
  - Do not pause harvesting solely because the current gift progress is complete.
  - Do not silently reintroduce restrictive festive-plant or mutation eligibility filters.
  - Do not guess per-crop point values. Report only observed progress changes.
  - Treat Fruit Items inventory capacity and Tinsel gift progress as separate values; verify the UI source/path before interpreting an x/y counter.
- Avoid changing unrelated shop, scanner, reclaimer, or utility features while fixing the collector.

## Debugging workflow
1. Capture the relevant code and line ranges.
2. Trace the toggle -> worker loop -> collector/submission function.
3. Check every early return and pause condition, including inventory-full, gift-complete, event-finished, remote-unavailable, and cooldown states.
4. Add concise diagnostics that explain why a worker paused and what condition resumes it.
5. Ensure a successful submit or a new gift cycle does not leave a stale pause latch.
6. Keep manual selling separate from collection and submission.
7. Explain what can be verified from code versus what requires the user to test in Roblox.

## Verification and delivery
- Fetch latest file and SHA immediately before editing.
- Update the file using that current SHA.
- Refetch the changed file and verify the expected code is present.
- Report commit/file paths and the actual checks performed.
- Never claim the game was tested unless the user ran it and shared the result.
