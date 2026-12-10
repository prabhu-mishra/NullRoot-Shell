#!/usr/bin/env python3
"""NullRoot-Shell: text size in apps (Settings → Display → Text size).

  textsize.py get          JSON: {factor, saved}   saved=false: the setting doesn't stick (no dconf)
  textsize.py set <f>      1.0, 1.1, 1.25, 1.5 …

GTK apps, Firefox, Chromium and Electron apps follow GNOME's text-scaling-factor.
Qt apps get the font size in qt6ct: your own qt6ct font is kept (only its size
changes) and comes back exactly at 1.0; with none, the GTK font is used.
"""
import json
import os
import re
import shutil
import subprocess
import sys

KEY = ["org.gnome.desktop.interface", "text-scaling-factor"]
HOME = os.path.expanduser("~")
CONF = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.join(HOME, ".config"), "qt6ct", "qt6ct.conf")
STATE = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.join(HOME, ".local/state"), "nullroot", "qt-font-before.json")


def gs(*args):
    r = subprocess.run(["gsettings", *args], capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else None


def factor():
    try:
        return round(float(gs("get", *KEY) or 1), 2)
    except ValueError:
        return 1.0


def gtk_font():
    """('Adwaita Sans', 11) from GNOME's font-name"""
    m = re.match(r"^'?(.*?)\s+(\d+(?:\.\d+)?)'?$", gs("get", "org.gnome.desktop.interface", "font-name") or "")
    return (m.group(1), float(m.group(2))) if m else ("Sans Serif", 11.0)


ENDING = "\n"                              # how the file ended (kept as it was)


def read_conf():
    global ENDING
    try:
        with open(CONF) as f:
            text = f.read()
    except OSError:
        return []
    ENDING = text[len(text.rstrip("\n")):] or "\n"
    return text.splitlines()


def general(lines):
    """the [Fonts] general= value, or None"""
    sec = ""
    for l in lines:
        if l.startswith("["):
            sec = l.strip()
        elif sec == "[Fonts]" and l.startswith("general="):
            return l[8:]
    return None


def write_general(lines, value):
    """set (or with None remove) [Fonts] general=, keeping everything else"""
    out, sec, done = [], "", False
    for l in lines:
        if l.startswith("["):
            if sec == "[Fonts]" and not done and value is not None:
                out.append("general=" + value)
                done = True
            sec = l.strip()
        elif sec == "[Fonts]" and l.startswith("general="):
            if value is not None and not done:
                out.append("general=" + value)
                done = True
            continue
        out.append(l)
    if value is not None and not done:
        if sec != "[Fonts]":
            if "[Fonts]" in [x.strip() for x in out]:
                # [Fonts] exists but wasn't last: add right after its header
                i = [x.strip() for x in out].index("[Fonts]")
                out.insert(i + 1, "general=" + value)
                done = True
            else:
                out += ["", "[Fonts]"]
        if not done:
            out.append("general=" + value)
    if value is None:                      # an empty [Fonts] left behind goes too
        i = [x.strip() for x in out].index("[Fonts]") if "[Fonts]" in [x.strip() for x in out] else -1
        if i >= 0 and all(not x.strip() or x.startswith("[") for x in out[i + 1:i + 2]) and \
                not any(x.strip() and not x.startswith("[") for x in out[i + 1:next((j for j in range(i + 1, len(out)) if out[j].startswith("[")), len(out))]):
            del out[i]
            while i > 0 and i <= len(out) and not out[i - 1].strip():
                del out[i - 1]
                i -= 1
    os.makedirs(os.path.dirname(CONF), exist_ok=True)
    if os.path.exists(CONF) and not os.path.exists(CONF + ".bak-nullroot-textsize"):
        shutil.copy2(CONF, CONF + ".bak-nullroot-textsize")
    tmp = CONF + ".tmp"
    with open(tmp, "w") as f:
        f.write("\n".join(out).rstrip("\n") + ENDING)
    os.replace(tmp, CONF)


def set_qt(f):
    lines = read_conf()
    cur = general(lines)
    try:
        with open(STATE) as s:
            before = json.load(s)          # {"general": <value before NullRoot changed it, or null>}
    except (OSError, ValueError):
        before = None
    if before is None:
        before = {"general": cur}
        os.makedirs(os.path.dirname(STATE), exist_ok=True)
        with open(STATE, "w") as s:
            json.dump(before, s)
    if abs(f - 1) < 0.01:                  # back to how it was
        write_general(lines, before["general"])
        os.remove(STATE)
        return
    if before["general"]:
        parts = before["general"].strip('"').split(",")
        try:
            size = float(parts[1])
        except (IndexError, ValueError):
            size = gtk_font()[1]
        parts[1] = str(round(size * f, 1)).rstrip("0").rstrip(".")
        value = ",".join(parts)
    else:
        fam, size = gtk_font()
        # QFont::toString: family, point size, pixel size, style hint, weight, style, underline, strike out, fixed pitch, (unused)
        value = f"{fam},{round(size * f, 1):g},-1,5,400,0,0,0,0,0"
    write_general(lines, '"' + value + '"' if before["general"] and before["general"].startswith('"') else value)


def main():
    a = sys.argv[1:]
    if a[:1] == ["get"]:
        print(json.dumps({"factor": factor(), "saved": True}))
    elif a[:1] == ["set"] and len(a) == 2:
        try:
            f = max(0.75, min(2.0, float(a[1])))
        except ValueError:
            sys.exit(__doc__)
        if gs("set", *KEY, str(f)) is None:
            print(json.dumps({"factor": factor(), "saved": False, "error": "gsettings failed"}))
            return
        set_qt(f)
        # a fresh process reads it back: without dconf, gsettings forgets it at once
        print(json.dumps({"factor": factor(), "saved": abs(factor() - f) < 0.01}))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
