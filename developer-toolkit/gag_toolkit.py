#!/usr/bin/env python3
"""GAG Developer Toolkit — read-only local source and report analyzer.

Uses only the Python standard library. It never executes Luau, attaches to Roblox,
reads process memory, calls game remotes, or changes game state.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import re
import sys
import urllib.error
import urllib.request
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

VERSION = "0.1.0"
SIGNATURES = {
    "dynamic_code_loading": [r"\bloadstring\b", r"\bgetfenv\b"],
    "http_or_remote_loading": [r"\bHttpGet\b", r"\bGetAsync\b", r"\bRequestAsync\b"],
    "remote_interaction": [r"\bFireServer\b", r"\bInvokeServer\b"],
    "filesystem_executor_apis": [r"\b(writefile|readfile|appendfile|makefolder|listfiles)\b"],
    "environment_executor_apis": [r"\b(getgenv|getrenv|identifyexecutor)\b"],
    "ui_and_runtime_observation": [r"GetDescendants", r"FindFirstChild", r"PlayerGui"],
    "event_terms": [r"event", r"quest", r"mission", r"objective", r"stock", r"reward"],
}

def now_iso() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds")

def entropy(text: str) -> float:
    if not text:
        return 0.0
    counts = Counter(text)
    n = len(text)
    return round(-sum((v/n) * math.log2(v/n) for v in counts.values()), 4)

def analyze_source(path: Path) -> dict:
    raw = path.read_bytes()
    text = raw.decode("utf-8", errors="replace")
    matches = {}
    for group, patterns in SIGNATURES.items():
        matches[group] = {
            pattern: len(re.findall(pattern, text, flags=re.IGNORECASE))
            for pattern in patterns
        }
    return {
        "tool_version": VERSION,
        "file": str(path),
        "scanned_at": now_iso(),
        "sha256": hashlib.sha256(raw).hexdigest(),
        "bytes": len(raw),
        "characters": len(text),
        "lines": len(text.splitlines()),
        "entropy_bits_per_character": entropy(text),
        "longest_line": max((len(line) for line in text.splitlines()), default=0),
        "signature_counts": matches,
        "notes": [
            "Static text analysis only; the file was not executed.",
            "A missing text match does not prove a capability is absent.",
            "A match is a review clue, not proof of malicious behavior.",
        ],
    }

def print_json(data: dict) -> None:
    print(json.dumps(data, indent=2, ensure_ascii=False))

def cmd_inspect(args) -> int:
    path = Path(args.file).expanduser()
    if not path.is_file():
        print(f"File not found: {path}", file=sys.stderr)
        return 2
    result = analyze_source(path)
    print_json(result)
    if args.output:
        Path(args.output).expanduser().write_text(json.dumps(result, indent=2), encoding="utf-8")
        print(f"\nSaved report: {args.output}")
    return 0

def cmd_snapshot(args) -> int:
    path = Path(args.file).expanduser()
    if not path.is_file():
        print(f"File not found: {path}", file=sys.stderr)
        return 2
    report = analyze_source(path)
    out = Path(args.output).expanduser()
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(f"Snapshot saved: {out}")
    print(f"SHA-256: {report['sha256']}")
    return 0

def cmd_compare(args) -> int:
    old_path, current_path = Path(args.snapshot).expanduser(), Path(args.file).expanduser()
    if not old_path.is_file() or not current_path.is_file():
        print("Snapshot or source file not found.", file=sys.stderr)
        return 2
    old = json.loads(old_path.read_text(encoding="utf-8"))
    new = analyze_source(current_path)
    changed = old.get("sha256") != new["sha256"]
    print_json({
        "changed": changed,
        "previous_sha256": old.get("sha256"),
        "current_sha256": new["sha256"],
        "previous_bytes": old.get("bytes"),
        "current_bytes": new["bytes"],
        "previous_lines": old.get("lines"),
        "current_lines": new["lines"],
        "current_signature_counts": new["signature_counts"],
        "message": "Source changed since snapshot." if changed else "No content change detected.",
    })
    return 0

def github_json(url: str) -> dict:
    req = urllib.request.Request(url, headers={
        "Accept": "application/vnd.github+json",
        "User-Agent": "GAG-Developer-Toolkit/" + VERSION,
    })
    with urllib.request.urlopen(req, timeout=20) as response:
        return json.loads(response.read().decode("utf-8"))

def cmd_watch(args) -> int:
    repo = args.repo.strip("/")
    if not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repo):
        print("Use owner/repository format.", file=sys.stderr)
        return 2
    branch = args.branch
    url = f"https://api.github.com/repos/{repo}/commits/{branch}"
    try:
        data = github_json(url)
    except (urllib.error.URLError, urllib.error.HTTPError, TimeoutError, ValueError) as exc:
        print(f"GitHub check failed: {exc}", file=sys.stderr)
        return 1
    sha = data.get("sha", "")
    message = data.get("commit", {}).get("message", "").splitlines()[0]
    state_path = Path(args.state).expanduser()
    previous = None
    if state_path.is_file():
        try:
            previous = json.loads(state_path.read_text(encoding="utf-8")).get("sha")
        except (json.JSONDecodeError, OSError):
            previous = None
    state_path.parent.mkdir(parents=True, exist_ok=True)
    state_path.write_text(json.dumps({
        "repo": repo, "branch": branch, "sha": sha,
        "commit_message": message, "checked_at": now_iso()
    }, indent=2), encoding="utf-8")
    print_json({
        "repository": repo, "branch": branch, "latest_sha": sha,
        "commit_message": message,
        "changed_since_last_check": (previous is not None and previous != sha),
        "first_check": previous is None,
        "state_file": str(state_path),
        "note": "Checks public GitHub commit history only; it does not detect private game updates.",
    })
    return 0

def cmd_event_report(args) -> int:
    path = Path(args.file).expanduser()
    if not path.is_file():
        print(f"Report not found: {path}", file=sys.stderr)
        return 2
    text = path.read_text(encoding="utf-8", errors="replace")
    lines = [line.strip() for line in text.splitlines() if line.strip()]
    sections = {
        "active_or_candidate": [],
        "uncertain_or_hidden": [],
        "missions_and_objectives": [],
        "shop_and_stock": [],
        "timers_and_progress": [],
    }
    for line in lines:
        low = line.lower()
        if any(tag in low for tag in ("active candidate", "visible candidate", "[active]", "active event")):
            sections["active_or_candidate"].append(line)
        if any(tag in low for tag in ("uncertain", "leftover", "hidden", "ended")):
            sections["uncertain_or_hidden"].append(line)
        if any(word in low for word in ("mission", "objective", "quest", "requirement", "task", "[storage]", "[world]")):
            sections["missions_and_objectives"].append(line)
        if any(word in low for word in ("shop", "stock", "sold out", "price", "restock")):
            sections["shop_and_stock"].append(line)
        if re.search(r"\b\d[\d,]*\s*/\s*\d[\d,]*\b", line) or re.search(r"\b\d{1,2}:\d{2}(?::\d{2})?\b", line):
            sections["timers_and_progress"].append(line)
    for key in sections:
        sections[key] = list(dict.fromkeys(sections[key]))[:100]
    print_json({
        "source_report": str(path),
        "analyzed_at": now_iso(),
        "line_count": len(lines),
        "sections": sections,
        "limitations": [
            "This summarizes text exported from a scanner; it does not connect to a live Roblox session.",
            "Labels are heuristic. Verify event status, objective meaning, and timer context in-game.",
        ],
    })
    return 0

def build_parser():
    parser = argparse.ArgumentParser(
        prog="gag-toolkit",
        description="Read-only GAG source, public GitHub update, and exported event-report tools."
    )
    parser.add_argument("--version", action="version", version=VERSION)
    sub = parser.add_subparsers(dest="command", required=True)

    p = sub.add_parser("inspect", help="Statically inspect a local Lua/Luau file.")
    p.add_argument("file")
    p.add_argument("--output", help="Optional JSON report path.")
    p.set_defaults(func=cmd_inspect)

    p = sub.add_parser("snapshot", help="Save a source fingerprint for later comparison.")
    p.add_argument("file")
    p.add_argument("--output", default="gag-toolkit-snapshot.json")
    p.set_defaults(func=cmd_snapshot)

    p = sub.add_parser("compare", help="Compare a source file with a saved snapshot.")
    p.add_argument("snapshot")
    p.add_argument("file")
    p.set_defaults(func=cmd_compare)

    p = sub.add_parser("watch", help="Check the latest public commit of a GitHub repository.")
    p.add_argument("repo", help="owner/repository")
    p.add_argument("--branch", default="main")
    p.add_argument("--state", default="gag-toolkit-watch.json")
    p.set_defaults(func=cmd_watch)

    p = sub.add_parser("event-report", help="Summarize a text report exported by a read-only event scanner.")
    p.add_argument("file")
    p.set_defaults(func=cmd_event_report)
    return parser

def main():
    args = build_parser().parse_args()
    try:
        return args.func(args)
    except KeyboardInterrupt:
        print("\nCancelled.", file=sys.stderr)
        return 130

if __name__ == "__main__":
    raise SystemExit(main())
