#!/usr/bin/env python3
"""PreToolUse hook to block creating or modifying files under workspace-root src/."""

import json
import os
import sys

BLOCKED_TOOLS = {"write_file", "edit_file"}


def emit(payload: dict) -> None:
    json.dump(payload, sys.stdout)
    sys.stdout.write("\n")


def is_within(path: str, directory: str) -> bool:
    return path == directory or path.startswith(directory.rstrip(os.sep) + os.sep)


def is_blocked_path(raw_path: str, workspace_paths: list[str], cwd: str) -> tuple[bool, str]:
    expanded = os.path.expanduser(raw_path)

    roots = [os.path.expanduser(p) for p in workspace_paths if isinstance(p, str) and p]
    if not roots and isinstance(cwd, str) and cwd:
        roots = [os.path.expanduser(cwd)]

    if os.path.isabs(expanded):
        candidates = [expanded]
    elif isinstance(cwd, str) and cwd:
        candidates = [os.path.join(os.path.expanduser(cwd), expanded)]
    elif roots:
        candidates = [os.path.join(r, expanded) for r in roots]
    else:
        rel_norm = os.path.normpath(expanded)
        if is_within(rel_norm, "src"):
            return True, f"Blocked write under src/: {raw_path}"
        return False, ""

    for root in roots:
        root_norm = os.path.normpath(os.path.abspath(root))
        src_norm = os.path.join(root_norm, "src")
        src_real = os.path.realpath(src_norm)

        for candidate in candidates:
            target_norm = os.path.normpath(candidate)
            target_real = os.path.realpath(target_norm)
            if is_within(target_norm, src_norm) or is_within(target_real, src_real):
                return True, f"Writing under workspace src/ is blocked by policy: {target_norm}"

    return False, ""


def main() -> None:
    try:
        data = json.load(sys.stdin)
        if not isinstance(data, dict):
            emit({"decision": "deny", "reason": "deny-write-src hook failed closed: invalid payload"})
            return

        tool_call = data.get("toolCall")
        if not isinstance(tool_call, dict):
            emit({"decision": "deny", "reason": "deny-write-src hook failed closed: missing toolCall"})
            return

        tool_name = tool_call.get("name")
        if tool_name not in BLOCKED_TOOLS:
            emit({"decision": "allow"})
            return

        args = tool_call.get("args")
        if not isinstance(args, dict):
            emit({"decision": "deny", "reason": "deny-write-src hook failed closed: missing tool args"})
            return

        raw_path = args.get("Path")
        if raw_path is None:
            raw_path = args.get("path")
        if not isinstance(raw_path, str) or not raw_path:
            emit({"decision": "deny", "reason": "deny-write-src hook failed closed: missing target Path"})
            return

        workspace_paths = data.get("workspacePaths")
        if not isinstance(workspace_paths, list):
            workspace_paths = []
        cwd = data.get("cwd") or ""

        blocked, reason = is_blocked_path(raw_path, workspace_paths, cwd)
        if blocked:
            emit({"decision": "deny", "reason": reason})
        else:
            emit({"decision": "allow"})
    except Exception as exc:
        emit({"decision": "deny", "reason": f"deny-write-src hook failed closed: {exc}"})


if __name__ == "__main__":
    main()
