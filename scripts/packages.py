#!/usr/bin/env python3
"""NullRoot-Shell package helper for the Install / remove apps panel (Super+Shift+I).

  packages.py search <text>   repo packages (pacman -Ss) + AUR (aur.archlinux.org RPC), JSON
  packages.py installed       packages you installed yourself (pacman -Qe), JSON
  packages.py info <name> [aur]   everything about one package, JSON
  packages.py cmd install|remove <name> [aur]   the shell command to run in a terminal

Every package says where it comes from ("source"):
  official     Arch's own repos (core, extra, multilib…): built and signed by Arch
  aur          the Arch User Repository: anyone can upload; you build it from its PKGBUILD
  thirdparty   any other repo you added to pacman.conf (chaotic-aur, …)
and who put it there ("by"): the Arch packager's username, or the AUR maintainer.

Only reads; installing and removing happen in a terminal so you see sudo's
password prompt and pacman's questions.
"""
import json
import re
import shutil
import subprocess
import sys
import time
import urllib.parse
import urllib.request

NAME = re.compile(r"^[a-z0-9@._+-]+$")
OFFICIAL = {"core", "extra", "multilib", "core-testing", "extra-testing", "multilib-testing",
            "gnome-unstable", "kde-unstable", "testing", "community", "community-testing"}
AUR_RPC = "https://aur.archlinux.org/rpc/v5/"


def run(cmd):
    return subprocess.run(cmd, capture_output=True, text=True).stdout


def installed_names():
    return set(run(["pacman", "-Qq"]).split())


def source_of(repo):
    return "aur" if repo == "aur" else "official" if repo in OFFICIAL else "thirdparty"


def who(packager):
    """'Jan Alexander Steffens (heftig) <heftig@archlinux.org>' -> 'heftig'"""
    if not packager or packager.startswith("Unknown"):
        return ""
    m = re.search(r"<([^@>]+)@archlinux\.org>", packager)
    if m:
        return m.group(1)
    m = re.search(r"\(([^)]+)\)", packager)
    if m:
        return m.group(1)
    return re.sub(r"\s*<[^>]*>", "", packager).strip()


def blocks(text):
    """pacman -Si / -Qi output -> one dict per package (continued lines joined)"""
    out, cur, key = [], {}, None
    for line in text.split("\n"):
        if not line.strip():
            if cur:
                out.append(cur)
            cur, key = {}, None
            continue
        if line.startswith(" ") and key:
            cur[key] += "\n" + line.strip()
            continue
        k, _, v = line.partition(":")
        key = k.strip()
        cur[key] = v.strip()
    if cur:
        out.append(cur)
    return out


def sync_info(names):
    """name (or repo/name) -> pacman -Si fields, in one call"""
    if not names:
        return {}
    res = {}
    for b in blocks(run(["pacman", "-Si", "--", *names])):
        if b.get("Name"):
            res.setdefault(b["Name"], b)
            res[b.get("Repository", "") + "/" + b["Name"]] = b
    return res


def aur_get(path):
    try:
        req = urllib.request.Request(AUR_RPC + path, headers={"User-Agent": "nullroot-shell"})
        return json.load(urllib.request.urlopen(req, timeout=6)).get("results", [])
    except Exception:
        return []


def aur_info(names):
    names = [n for n in names if NAME.match(n)]
    res = {}
    for i in range(0, len(names), 100):
        q = "&".join("arg[]=" + urllib.parse.quote(n) for n in names[i:i + 100])
        for r in aur_get("info?" + q):
            res[r["Name"]] = r
    return res


def repo_search(words):
    out, cur = [], None
    for line in run(["pacman", "-Ss", "--", *words]).split("\n"):
        if line and not line.startswith(" "):
            m = re.match(r"(\S+)/(\S+) (\S+)", line)
            if m:
                cur = {"name": m.group(2), "repo": m.group(1), "version": m.group(3), "desc": "",
                       "installed": "[installed" in line, "aur": False, "source": source_of(m.group(1)), "by": ""}
                out.append(cur)
        elif cur and line.strip():
            cur["desc"] = line.strip()
    return out


def aur_row(r, have):
    return {"name": r["Name"], "repo": "aur", "version": r.get("Version", ""), "desc": r.get("Description") or "",
            "installed": r["Name"] in have, "aur": True, "votes": r.get("NumVotes", 0),
            "source": "aur", "by": r.get("Maintainer") or "", "orphan": not r.get("Maintainer"),
            "outOfDate": bool(r.get("OutOfDate"))}


def aur_search(text, have):
    helper = shutil.which("yay") or shutil.which("paru")
    if not helper or len(text) < 2:
        return []
    res = sorted(aur_get("search/" + urllib.parse.quote(text) + "?by=name-desc"),
                 key=lambda r: -(r.get("Popularity") or 0))[:25]
    return [aur_row(r, have) for r in res]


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
    repo = rank(repo_search(words), text)[:40]
    # who packaged each one (one pacman call for all of them)
    info = sync_info([r["repo"] + "/" + r["name"] for r in repo])
    for r in repo:
        r["by"] = who(info.get(r["repo"] + "/" + r["name"], {}).get("Packager", ""))
    names = {r["name"] for r in repo}
    aur = [r for r in aur_search(text, have) if r["name"] not in names]
    return repo + rank(aur, text)[:20]


def installed():
    rows = []
    for b in blocks(run(["pacman", "-Qei"])):
        if not b.get("Name"):
            continue
        rows.append({"name": b["Name"], "installed": True, "aur": False, "repo": "", "desc": b.get("Description", ""),
                     "version": b.get("Version", ""), "size": b.get("Installed Size", ""),
                     "by": who(b.get("Packager", "")), "source": "official"})
    foreign = set(run(["pacman", "-Qmq"]).split())
    native = [r["name"] for r in rows if r["name"] not in foreign]
    repos = sync_info(native)
    aur = aur_info([r["name"] for r in rows if r["name"] in foreign])
    for r in rows:
        if r["name"] in foreign:
            r["aur"] = True
            r["repo"] = "aur"
            a = aur.get(r["name"])
            # not in the AUR (any more), or built by hand; unknown if the AUR couldn't be reached
            r["source"] = "aur" if a or not aur else "local"
            r["by"] = (a or {}).get("Maintainer") or ""
            r["orphan"] = bool(a) and not a.get("Maintainer")
        else:
            r["repo"] = repos.get(r["name"], {}).get("Repository", "")
            r["source"] = source_of(r["repo"]) if r["repo"] else "official"
    return rows


def day(epoch):
    return time.strftime("%d %b %Y", time.localtime(epoch)) if epoch else ""


def clean(v):
    return "" if v in (None, "", "None") else v


def info(name, aur):
    """everything about one package: [label, value] rows, links, and a word about the source"""
    if not NAME.match(name):
        sys.exit("bad package name")
    local = {b["Name"]: b for b in blocks(run(["pacman", "-Qi", "--", name])) if b.get("Name")}.get(name)
    if aur:
        a = aur_info([name]).get(name)
        if not a and not local:
            return {"name": name, "error": "Couldn't reach the AUR, or there's no such package."}
        a = a or {}
        rows = [
            ["Maintainer", a.get("Maintainer") or ("no one (orphaned)" if a else "")],
            ["Co-maintainers", ", ".join(a.get("CoMaintainers") or [])],
            ["First uploaded by", a.get("Submitter") or ""],
            ["First uploaded", day(a.get("FirstSubmitted"))],
            ["Last updated", day(a.get("LastModified"))],
            ["Out of date", ("flagged " + day(a.get("OutOfDate"))) if a.get("OutOfDate") else ""],
            ["Votes", str(a.get("NumVotes", "")) if a else ""],
            ["Popularity", ("%.2f" % a["Popularity"]) if a.get("Popularity") is not None else ""],
            ["Version", a.get("Version") or (local or {}).get("Version", "")],
            ["Installed", (local or {}).get("Version", "")],
            ["Licenses", ", ".join(a.get("License") or [])],
            ["Website", a.get("URL") or ""],
            ["Depends on", "  ".join(a.get("Depends") or [])],
            ["Build needs", "  ".join(a.get("MakeDepends") or [])],
            ["Optional", "\n".join(a.get("OptDepends") or [])],
            ["Keywords", ", ".join(a.get("Keywords") or [])],
            ["Package base", a.get("PackageBase") or ""],
        ]
        base = a.get("PackageBase") or name
        links = [["AUR page", "https://aur.archlinux.org/packages/" + name],
                 ["PKGBUILD", "https://aur.archlinux.org/cgit/aur.git/tree/PKGBUILD?h=" + urllib.parse.quote(base)]]
        if a.get("URL"):
            links.append(["Website", a["URL"]])
        return {"name": name, "source": "aur" if a else "local", "repo": "aur", "version": a.get("Version", ""),
                "desc": a.get("Description") or (local or {}).get("Description", ""),
                "by": a.get("Maintainer") or "", "installed": bool(local),
                "rows": [r for r in rows if clean(r[1])], "links": links}

    s = sync_info([name]).get(name)
    if not s and local:
        return info(name, True)               # installed but in no repo: from the AUR (or built here)
    b = s or local
    if not b:
        return {"name": name, "error": "No such package in your repos."}
    repo = (s or {}).get("Repository", "")
    rows = [
        ["Repository", repo],
        ["Packager", b.get("Packager", "")],
        ["Built", b.get("Build Date", "")],
        ["Version", b.get("Version", "")],
        ["Installed", (local or {}).get("Version", "")],
        ["Installed on", (local or {}).get("Install Date", "")],
        ["Download size", (s or {}).get("Download Size", "")],
        ["Installed size", b.get("Installed Size", "")],
        ["Licenses", b.get("Licenses", "")],
        ["Website", b.get("URL", "")],
        ["Groups", b.get("Groups", "")],
        ["Depends on", b.get("Depends On", "")],
        ["Optional", b.get("Optional Deps", "")],
        ["Provides", b.get("Provides", "")],
        ["Conflicts with", b.get("Conflicts With", "")],
        ["Replaces", b.get("Replaces", "")],
        ["Checked with", b.get("Validated By", "")],
    ]
    links = []
    if repo in OFFICIAL:
        arch = b.get("Architecture", "x86_64")
        links.append(["Arch page", f"https://archlinux.org/packages/{repo}/{arch}/{name}/"])
    if b.get("URL"):
        links.append(["Website", b["URL"]])
    return {"name": name, "source": source_of(repo) if repo else "local", "repo": repo, "version": b.get("Version", ""),
            "desc": b.get("Description", ""), "by": who(b.get("Packager", "")), "installed": bool(local),
            "rows": [r for r in rows if clean(r[1])], "links": links}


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
    elif a[0] == "info" and len(a) >= 2:
        print(json.dumps(info(a[1], len(a) > 2 and a[2] == "aur")))
    elif a[0] == "cmd" and len(a) >= 3:
        print(cmd(a[1], a[2], len(a) > 3 and a[3] == "aur"))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
