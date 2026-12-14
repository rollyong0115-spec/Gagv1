---
name: github-engineer
description: Safely inspect, edit, commit, and verify the user's GitHub repositories for ongoing projects.
---

# GitHub Engineer Skill

## Primary repository
- Repository: `rollyong0115-spec/Gagv1`
- Main source: `Gag. Lua` (filename includes a space).
- Raw loader currently used by the user:
  `loadstring(game:HttpGet("https://raw.githubusercontent.com/rollyong0115-spec/Gagv1/main/Gag.%20Lua"))()`

## Required workflow
1. Discover the exact GitHub tool schemas when not already available.
2. Fetch the latest file or directory content from the default branch; never edit based on an old pasted copy.
3. Preserve filenames, branch, and unrelated changes.
4. For existing files, pass the latest blob SHA to the update operation.
5. For new files, confirm the path does not already exist before creating it.
6. Make sequential writes when multiple changes depend on each other.
7. Fetch every changed file after the write and verify its content.
8. Report the commit result and verification honestly.

## Safety
- Never overwrite the main script with a partial excerpt.
- Do not invent commit hashes, branch names, file paths, or successful results.
- If a write fails or a SHA conflict occurs, refetch and reconcile before retrying.
- Keep unrelated changes out of a bug-fix commit.
- Do not expose credentials, tokens, secrets, or private repository data in output.
- Ask before destructive actions, broad refactors, or changing repository visibility.

## Response format
Summarize:
- files changed,
- behavior changed,
- commit verification,
- anything not tested.

Distinguish repository verification from runtime testing. A successful GitHub commit does not prove the Roblox script works in-game.
