#!/usr/bin/env python3
"""NullRoot-Shell package helper for the Install / remove apps panel (Super+Shift+I).

  packages.py search <text>   repo packages (pacman -Ss) + AUR (aur.archlinux.org RPC), JSON
  packages.py installed       packages you installed yourself (pacman -Qe), JSON
  packages.py cmd install|remove <name> [aur]   the shell command to run in a terminal

Only reads; installing and removing happen in a terminal so you see sudo's
password prompt and pacman's questions.
"""
import json
import re
import shutil
import subprocess
import sys
import urllib.parse
import urllib.request

NAME = re.compile(r"^[a-z0-9@._+-]+$")


def run(cmd):
    return subprocess.run(cmd, capture_output=True, text=True).stdout


def installed_names():
    return set(run(["pacman", "-Qq"]).split())


def repo_search(words):
    out, cur = [], None
    for line in run(["pacman", "-Ss", "--", *words]).split("\n"):
        if line and not line.startswith(" "):
            m = re.match(r"(\S+)/(\S+) (\S+)", line)
            if m:
                cur = {"name": m.group(2), "repo": m.group(1), "version": m.group(3), "desc": "",
                       "installed": "[installed" in line, "aur": False}
                out.append(cur)
        elif cur and line.strip():
            cur["desc"] = line.strip()
    return out


def aur_search(text, have):
    helper = shutil.which("yay") or shutil.which("paru")
    if not helper or len(text) < 2:
        return []
    try:
        url = "https://aur.archlinux.org/rpc/v5/search/" + urllib.parse.quote(text) + "?by=name-desc"
        req = urllib.request.Request(url, headers={"User-Agent": "nullroot-shell"})
        data = json.load(urllib.request.urlopen(req, timeout=6))
    except Exception:
        return []
    res = sorted(data.get("results", []), key=lambda r: -(r.get("Popularity") or 0))[:25]
    return [{"name": r["Name"], "repo": "aur", "version": r.get("Version", ""), "desc": r.get("Description") or "",
             "installed": r["Name"] in have, "aur": True, "votes": r.get("NumVotes", 0)} for r in res]


def rank(rows, text):
    t = text.lower()

    def score(r):
        n = r["name"].lower()
        return (0 if n == t else 1 if n.startswith(t) else 2 if t in n else 3, r["aur"], len(n))
    return sorted(rows, key=score)


def search(text):
    words = text.split()
    if not words:
        return []
    have = installed_names()
    repo = repo_search(words)
    names = {r["name"] for r in repo}
    aur = [r for r in aur_search(text, have) if r["name"] not in names]
    return rank(repo, text)[:40] + rank(aur, text)[:20]


def installed():
    rows, cur = [], {}
    for line in run(["pacman", "-Qei"]).split("\n"):
        if not line.strip():
            if cur.get("name"):
                rows.append(cur)
            cur = {}
            continue
        k, _, v = line.partition(":")
        k, v = k.strip(), v.strip()
        if k == "Name":
            cur = {"name": v, "installed": True, "aur": False, "repo": "", "desc": "", "version": ""}
        elif k == "Version":
            cur["version"] = v
        elif k == "Description":
            cur["desc"] = v
        elif k == "Installed Size":
            cur["size"] = v
    if cur.get("name"):
        rows.append(cur)
    foreign = set(run(["pacman", "-Qmq"]).split())
    for r in rows:
        if r["name"] in foreign:
            r["aur"] = True
            r["repo"] = "aur"
    return rows


def cmd(action, name, aur):
    if not NAME.match(name):
        sys.exit("bad package name")
    helper = shutil.which("yay") or shutil.which("paru") or "yay"
    if action == "install":
        c = f"{helper} -S --needed {name}" if aur else f"sudo pacman -S --needed {name}"
    else:
        c = f"sudo pacman -Rns {name}"
    return c


def main():
    a = sys.argv[1:]
    if not a:
        sys.exit(__doc__)
    if a[0] == "search":
        print(json.dumps(search(" ".join(a[1:]))))
    elif a[0] == "installed":
        print(json.dumps(installed()))
    elif a[0] == "cmd" and len(a) >= 3:
        print(cmd(a[1], a[2], len(a) > 3 and a[3] == "aur"))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
