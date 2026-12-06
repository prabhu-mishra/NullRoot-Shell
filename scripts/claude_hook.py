#!/usr/bin/env python3
"""NullRoot-Shell: Claude Code hook → the Claude dock (services/ClaudeWatch.qml).

Claude Code runs scripts/claude-hook.sh (which runs this) on its hook events,
with the event as JSON on stdin. Most events are only passed on so the dock
knows what each session is doing (SessionStart, UserPromptSubmit, Stop,
Notification, SessionEnd) and the hook returns at once.

PermissionRequest is the one that waits: the dock shows what Claude wants to
do with Allow / Always allow / Deny buttons, and the answer goes back to
Claude. If NullRoot isn't running, you choose "In terminal", or nobody answers
in time, the hook says nothing, and Claude asks in the terminal as usual.
It never allows anything by itself.
"""
import base64
import json
import os
import subprocess
import sys
import time
import uuid

NR = os.path.dirname(os.path.dirname(os.path.realpath(__file__)))
ANSWERS = os.path.join(os.path.expanduser("~"), ".cache", "nullroot", "claude-answers")


def parents():
    """this Claude's process and its parents (the terminal among them)"""
    out, pid = [], os.getppid()
    for _ in range(12):
        if pid <= 1:
            break
        out.append(str(pid))
        try:
            with open(f"/proc/{pid}/stat") as f:
                pid = int(f.read().rsplit(")", 1)[1].split()[1])
        except (OSError, ValueError, IndexError):
            break
    return ",".join(out)


def slim(ev):
    """only what the dock shows: no file contents, no long outputs"""
    keep = {k: ev.get(k) for k in ("hook_event_name", "session_id", "cwd", "message", "notification_type",
                                   "tool_name", "permission_mode", "source", "reason", "prompt", "is_interrupt") if k in ev}
    if "prompt" in keep and isinstance(keep["prompt"], str):
        keep["prompt"] = keep["prompt"][:160]
    ti = ev.get("tool_input")
    if isinstance(ti, dict):
        small = {}
        for k in ("command", "description", "file_path", "path", "url", "pattern", "query", "notebook_path", "skill", "prompt"):
            v = ti.get(k)
            if isinstance(v, str):
                small[k] = v[:600]
        for k in ("content", "new_string", "old_string"):
            v = ti.get(k)
            if isinstance(v, str):
                small[k] = v[:300]
                small[k + "_lines"] = v.count("\n") + 1
        keep["tool_input"] = small
    sug = ev.get("permission_suggestions")
    if isinstance(sug, list):
        keep["suggestions"] = len(sug)
        # rules it offers to remember, as words for the button
        rules = []
        for s in sug:
            if isinstance(s, dict):
                for r in s.get("rules", []) or []:
                    if isinstance(r, dict):
                        rules.append(r.get("toolName", "") + (f"({r['ruleContent']})" if r.get("ruleContent") else ""))
                if s.get("type") == "setMode" and s.get("mode"):
                    rules.append("mode: " + str(s["mode"]))
                if s.get("type") == "addDirectories":
                    rules += ["folder " + d for d in s.get("directories", []) or []]
        keep["rules"] = rules[:4]
    return keep


def send(kind, payload, pids, rid=""):
    b64 = base64.b64encode(json.dumps(payload).encode()).decode()
    try:
        r = subprocess.run(["qs", "-p", NR, "ipc", "call", "claude", kind, b64, pids, rid],
                           capture_output=True, timeout=3)
        return r.returncode == 0
    except (OSError, subprocess.TimeoutExpired):
        return False


def fallback_notify(ev):
    name = ev.get("hook_event_name")
    if name not in ("Stop", "Notification"):
        return
    p = os.path.basename(ev.get("cwd") or "")
    title = ("Claude finished" if name == "Stop" else "Claude needs you") + (f" · {p}" if p else "")
    subprocess.Popen(["notify-send", "-a", "Claude Code", title, ev.get("message") or ""],
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)


def main():
    try:
        ev = json.loads(sys.stdin.read(4 * 1024 * 1024) or "{}")
    except ValueError:
        return
    name = ev.get("hook_event_name", "")
    pids = parents()

    if name != "PermissionRequest":
        # hand it over in the background so Claude never waits on us
        if os.fork() == 0:
            os.setsid()
            if not send("event", slim(ev), pids):
                fallback_notify(ev)
            os._exit(0)
        return

    # ── a permission: ask in the dock, wait for the answer ──
    rid = uuid.uuid4().hex[:12]
    os.makedirs(ANSWERS, mode=0o700, exist_ok=True)
    # answers nobody picked up (the card was answered after we stopped waiting)
    for f in os.listdir(ANSWERS):
        p = os.path.join(ANSWERS, f)
        try:
            if f.endswith(".json") and time.time() - os.path.getmtime(p) > 3600:
                os.remove(p)
        except OSError:
            pass
    ans_file = os.path.join(ANSWERS, rid + ".json")
    if not send("ask", slim(ev), pids, rid):
        return                                    # NullRoot isn't there: the terminal asks
    wait = 120
    try:
        with open(os.path.join(ANSWERS, "wait")) as f:
            wait = max(10, min(590, int(f.read().strip())))
    except (OSError, ValueError):
        pass
    deadline = time.time() + wait
    answer = None
    while time.time() < deadline:
        if os.path.exists(ans_file):
            try:
                with open(ans_file) as f:
                    answer = json.load(f)
            except (OSError, ValueError):
                answer = None
            try:
                os.remove(ans_file)
            except OSError:
                pass
            break
        time.sleep(0.15)
    if answer is None:
        send("expired", {"session_id": ev.get("session_id")}, pids, rid)
        return                                    # nobody answered: the terminal asks
    how = answer.get("answer")
    if how == "allow":
        decision = {"behavior": "allow"}
    elif how == "always":
        decision = {"behavior": "allow"}
        if isinstance(ev.get("permission_suggestions"), list) and ev["permission_suggestions"]:
            decision["updatedPermissions"] = ev["permission_suggestions"]
    elif how in ("deny", "stop"):
        decision = {"behavior": "deny", "message": "Denied from the NullRoot dock" + (". Stop and wait for me." if how == "stop" else ".")}
        if how == "stop":
            decision["interrupt"] = True
    else:
        return                                    # "terminal": let Claude ask there
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "PermissionRequest", "decision": decision}}))


if __name__ == "__main__":
    main()
