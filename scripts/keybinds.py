#!/usr/bin/env python3
"""NullRoot-Shell keybind list for the cheatsheet (Super+K).

Reads hl.bind(...) lines from your Hyprland Lua config (and files it
require()s / dofile()s next to it) and prints JSON:
  [{"keys": "Super + W", "what": "Terminal", "group": "Apps"}, ...]
The trailing `-- comment` on a bind line wins as its name; otherwise the
name comes from what the bind runs.

usage: keybinds.py [hyprland.lua]
"""
import json
import os
import re
import sys

HOME = os.path.expanduser("~")

KEYNAMES = {
    "RETURN": "Enter", "ESCAPE": "Esc", "TAB": "Tab", "SPACE": "Space", "PRINT": "Print",
    "LEFT": "←", "RIGHT": "→", "UP": "↑", "DOWN": "↓", "MOUSE_DOWN": "Scroll down", "MOUSE_UP": "Scroll up",
    "MOUSE:272": "Left drag", "MOUSE:273": "Right drag", "BACKSPACE": "Backspace", "DELETE": "Delete",
    "XF86AUDIORAISEVOLUME": "Volume up", "XF86AUDIOLOWERVOLUME": "Volume down", "XF86AUDIOMUTE": "Mute",
    "XF86AUDIOMICMUTE": "Mic mute", "XF86MONBRIGHTNESSUP": "Brightness up", "XF86MONBRIGHTNESSDOWN": "Brightness down",
    "XF86AUDIONEXT": "Next track", "XF86AUDIOPREV": "Previous track", "XF86AUDIOPLAY": "Play", "XF86AUDIOPAUSE": "Pause",
}
MODS = {"SUPER": "Super", "SHIFT": "Shift", "CTRL": "Ctrl", "CONTROL": "Ctrl", "ALT": "Alt", "MOD4": "Super"}

# what NullRoot ipc calls do
IPC = {
    "launcher toggle": ("Launcher", "Shell"), "controlcenter toggle": ("Control centre", "Shell"),
    "wallpaper toggle": ("Wallpaper dock", "Shell"), "settings toggle": ("NullRoot Settings", "Shell"),
    "session toggle": ("Power menu", "Shell"), "lock lock": ("Lock screen", "Shell"),
    "overview toggle": ("Workspace overview", "Shell"), "clipboard toggle": ("Clipboard history", "Shell"),
    "notifications toggle": ("Notifications", "Shell"), "momo toggle": ("Momo", "Shell"),
    "keybinds toggle": ("This cheatsheet", "Shell"), "packages toggle": ("Install / remove apps", "Shell"),
    "capture toggle": ("Screenshot bar", "Capture"), "capture region": ("Screenshot a region", "Capture"),
    "capture record": ("Record screen / stop", "Capture"), "brightness up": ("Brightness up", "Media"),
    "brightness down": ("Brightness down", "Media"),
}
DSP = [
    (r"window\.close", "Close window", "Windows"), (r"window\.float", "Float / tile window", "Windows"),
    (r"window\.fullscreen", "Fullscreen", "Windows"), (r"window\.pseudo", "Pseudo-tile", "Windows"),
    (r"window\.drag", "Move window", "Windows"), (r"window\.resize", "Resize window", "Windows"),
    (r"togglesplit", "Swap split", "Windows"), (r"window\.pin", "Pin window", "Windows"),
    (r"toggle_special", "Scratchpad", "Workspaces"), (r'move\(\{ *workspace *= *"special', "Send to scratchpad", "Workspaces"),
    (r'workspace *= *"e\+1"', "Next workspace", "Workspaces"), (r'workspace *= *"e-1"', "Previous workspace", "Workspaces"),
    (r"focus\(\{ *direction", "Focus {dir}", "Windows"), (r"exit\(\)", "Log out", "Session"),
]


def pretty_keys(expr, mainmod):
    """'mainMod .. " + SHIFT + W"' → 'Super + Shift + W'."""
    s = re.sub(r"\bmainMod\b\s*\.\.\s*", f'"{mainmod} + " .. ', expr)
    s = "".join(re.findall(r'"([^"]*)"', s)) or s
    parts = [p.strip() for p in s.split("+") if p.strip()]
    out = []
    for p in parts:
        u = p.upper()
        out.append(MODS.get(u) or KEYNAMES.get(u) or (p.upper() if len(p) == 1 else p))
    return " + ".join(out)


def describe(action):
    m = re.search(r"ipc call (\w+) (\w+)", action)
    if m and f"{m.group(1)} {m.group(2)}" in IPC:
        return IPC[f"{m.group(1)} {m.group(2)}"]
    m = re.search(r"nr-open (\w+)", action)
    if m:
        return ({"browser": "Browser", "editor": "Code editor", "ai": "AI agent in terminal",
                 "files": "File manager", "terminal": "Terminal"}.get(m.group(1), m.group(1).title()), "Apps")
    for pat, name, group in DSP:
        mm = re.search(pat, action)
        if mm:
            d = re.search(r'direction *= *"(\w+)"', action)
            return name.format(dir=d.group(1) if d else ""), group
    if re.search(r"wpctl.*(SINK|SOURCE)", action):
        if "SOURCE" in action:
            return "Mic mute", "Media"
        return ("Mute" if "mute" in action else "Volume up" if "+" in action else "Volume down"), "Media"
    m = re.search(r"playerctl ([\w-]+)", action)
    if m:
        return {"next": "Next track", "previous": "Previous track", "play-pause": "Play / pause"}.get(m.group(1), m.group(1)), "Media"
    m = re.search(r"exec_cmd\((\w+)\)", action)
    if m:
        return {"terminal": "Terminal", "fileManager": "File manager", "menu": "App menu", "browser": "Browser"}.get(m.group(1), m.group(1)), "Apps"
    m = re.search(r'exec_cmd\("([^"]+)"', action)
    if m:
        return m.group(1).split()[0].split("/")[-1], "Apps"
    return action.strip()[:40], "Other"


def split_args(s):
    """Top-level comma split of a call's argument text."""
    depth, cur, out, q = 0, "", [], None
    for ch in s:
        if q:
            cur += ch
            if ch == q:
                q = None
            continue
        if ch in "\"'":
            q = ch
        elif ch in "({[":
            depth += 1
        elif ch in ")}]":
            if depth == 0:
                break
            depth -= 1
        elif ch == "," and depth == 0:
            out.append(cur)
            cur = ""
            continue
        cur += ch
    out.append(cur)
    return out


def parse(path, seen=None):
    seen = seen or set()
    if path in seen or not os.path.exists(path):
        return [], "SUPER"
    seen.add(path)
    text = open(path).read()
    mm = re.search(r'mainMod\s*=\s*"(\w+)"', text)
    mainmod = mm.group(1) if mm else "SUPER"
    rows = []
    lines = text.split("\n")
    i = 0
    while i < len(lines):
        line = lines[i]
        code = line.split("--")[0] if not line.strip().startswith("--") else ""
        # workspace loop: for i = 1, 10 do ... hl.bind(mainMod .. " + " .. key, focus workspace)
        if re.match(r"\s*for\s+\w+\s*=\s*1\s*,\s*(\d+)", code):
            n = int(re.match(r"\s*for\s+\w+\s*=\s*1\s*,\s*(\d+)", code).group(1))
            body = []
            j = i + 1
            while j < len(lines) and not re.match(r"^end\b", lines[j].strip()):
                body.append(lines[j]); j += 1
            joined = "\n".join(body)
            last = min(n, 10) % 10
            if "focus({ workspace" in joined.replace("  ", " ") or re.search(r"focus\(\{\s*workspace", joined):
                rows.append({"keys": "Super + 0…9" if last == 0 else f"Super + 1…{last}", "what": "Go to workspace", "group": "Workspaces"})
            if re.search(r"move\(\{\s*workspace", joined):
                rows.append({"keys": "Super + Shift + 0…9" if last == 0 else f"Super + Shift + 1…{last}", "what": "Move window to workspace", "group": "Workspaces"})
            i = j + 1
            continue
        m = re.search(r"hl\.bind\((.*)", code)
        if m:
            args = split_args(m.group(1))
            if len(args) >= 2 and "..\" + \" .. key" not in args[0].replace(" ", ""):
                comment = line.split("--", 1)[1].strip() if "--" in line else ""
                comment = re.sub(r"\s*\((was|dwindle)[^)]*\)\s*$", "", comment).strip()
                comment = re.sub(r"^NullRoot\s+", "", comment)
                if re.match(r"(was|dwindle)\b", comment, re.I):
                    comment = ""
                what, group = describe(args[1])
                if comment and comment.lower() not in ("dwindle only",):
                    what = comment[0].upper() + comment[1:]
                rows.append({"keys": pretty_keys(args[0], mainmod), "what": what, "group": group})
        for req in re.findall(r'(?:require|dofile)\s*\(?\s*"([^"]+)"', code):
            p = req if req.endswith(".lua") else req.replace(".", "/") + ".lua"
            sub, _ = parse(os.path.join(os.path.dirname(path), p), seen)
            rows += sub
        i += 1
    return rows, mainmod


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HOME, ".config", "hypr", "hyprland.lua")
    rows, _ = parse(os.path.expanduser(path))
    # same keys twice: the later bind wins in Hyprland
    seen, out = {}, []
    for r in rows:
        seen[r["keys"]] = r
    order = ["Shell", "Apps", "Windows", "Workspaces", "Capture", "Media", "Session", "Other"]
    out = sorted(seen.values(), key=lambda r: (order.index(r["group"]) if r["group"] in order else 99))
    print(json.dumps(out, ensure_ascii=False))


if __name__ == "__main__":
    main()
