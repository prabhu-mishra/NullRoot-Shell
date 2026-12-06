#!/usr/bin/env python3
"""Data for NullRoot desktop widgets. Each command prints JSON.

  widgetdata.py thermal          CPU/GPU temperatures, fans, GPU load and power, power profile
  widgetdata.py github <user>    a year of public contributions + streaks (cached 1 h)
  widgetdata.py steam            installed Steam games, last played first, with cover art
  widgetdata.py fetch            user@host, OS, kernel, uptime, shell, CPU, GPU, memory, packages
"""
import glob
import html
import json
import os
import re
import shutil
import subprocess
import sys
import time
import urllib.request

HOME = os.path.expanduser("~")
CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.join(HOME, ".cache")), "nullroot")


def run(*a, timeout=6):
    try:
        return subprocess.run(a, capture_output=True, text=True, timeout=timeout).stdout
    except Exception:
        return ""


def read(p, d=""):
    try:
        return open(p).read().strip()
    except OSError:
        return d


# ── thermal ──
def thermal():
    out = {"cpu": None, "gpu": None, "fans": [], "profile": "", "profiles": []}
    try:
        s = json.loads(run("sensors", "-j") or "{}")
    except ValueError:
        s = {}
    cpu = 0
    for chip, v in s.items():
        for feat in v.values():
            if not isinstance(feat, dict):
                continue
            for k, val in feat.items():
                if not isinstance(val, (int, float)):
                    continue
                if k.startswith("fan") and k.endswith("_input"):
                    out["fans"].append(round(val))
                elif k.endswith("_input") and k.startswith("temp") and any(c in chip for c in ("coretemp", "k10temp", "zenpower")):
                    cpu = max(cpu, val)
    out["cpu"] = round(cpu) if cpu else None
    if shutil.which("nvidia-smi"):
        q = run("nvidia-smi", "--query-gpu=name,temperature.gpu,utilization.gpu,power.draw,fan.speed", "--format=csv,noheader,nounits")
        p = [x.strip() for x in q.split("\n")[0].split(",")] if q.strip() else []
        if len(p) >= 4:
            num = lambda x: float(x) if re.match(r"^[\d.]+$", x) else None
            out["gpu"] = {"name": re.sub(r"^NVIDIA (GeForce )?", "", p[0]), "temp": num(p[1]), "load": num(p[2]),
                          "power": num(p[3]), "fan": num(p[4]) if len(p) > 4 else None}
    if out["gpu"] is None:
        for d in glob.glob("/sys/class/drm/card*/device/hwmon/hwmon*/temp1_input"):
            t = read(d)
            if t.isdigit():
                out["gpu"] = {"name": "GPU", "temp": int(t) / 1000, "load": None, "power": None, "fan": None}
                break
    out["profile"] = read("/sys/firmware/acpi/platform_profile")
    out["profiles"] = read("/sys/firmware/acpi/platform_profile_choices").split()
    if shutil.which("powerprofilesctl"):
        out["profile"] = run("powerprofilesctl", "get").strip() or out["profile"]
        out["profiles"] = ["power-saver", "balanced", "performance"]
        out["ppd"] = True
    return out


# ── github: the public contributions page, read without a token ──
def github(user):
    if not re.match(r"^[A-Za-z0-9-]{1,39}$", user or ""):
        return {"error": "Type a GitHub username"}
    os.makedirs(CACHE, exist_ok=True)
    cache = os.path.join(CACHE, f"github-{user.lower()}.json")
    if os.path.exists(cache) and time.time() - os.path.getmtime(cache) < 3600:
        return json.load(open(cache))
    try:
        req = urllib.request.Request(f"https://github.com/users/{user}/contributions",
                                     headers={"User-Agent": "nullroot-widgets"})
        page = urllib.request.urlopen(req, timeout=12).read().decode("utf-8", "replace")
    except Exception as e:
        if os.path.exists(cache):
            return json.load(open(cache))
        return {"error": "Couldn't reach GitHub" if "404" not in str(e) else "No such user"}
    # each day is a cell with a date and a level; the count sits in a tooltip naming that cell
    cells = {}
    for m in re.finditer(r'<td[^>]*?data-date="(\d{4}-\d\d-\d\d)"[^>]*?id="([^"]+)"[^>]*?data-level="(\d)"', page):
        cells[m.group(2)] = {"date": m.group(1), "level": int(m.group(3)), "count": 0}
    for m in re.finditer(r'<td[^>]*?id="([^"]+)"[^>]*?data-date="(\d{4}-\d\d-\d\d)"[^>]*?data-level="(\d)"', page):
        cells.setdefault(m.group(1), {"date": m.group(2), "level": int(m.group(3)), "count": 0})
    for m in re.finditer(r'<tool-tip[^>]*for="([^"]+)"[^>]*>([^<]*)</tool-tip>', page):
        n = re.match(r"\s*(\d+)", html.unescape(m.group(2)))
        if m.group(1) in cells and n:
            cells[m.group(1)]["count"] = int(n.group(1))
    days = sorted(cells.values(), key=lambda d: d["date"])
    if not days:
        return {"error": "No contributions found"}
    total = sum(d["count"] for d in days)
    best = cur = run_ = 0
    for d in days:
        run_ = run_ + 1 if d["level"] > 0 else 0
        best = max(best, run_)
    today = time.strftime("%Y-%m-%d")
    for d in reversed(days):
        if d["date"] > today:
            continue
        if d["level"] > 0:
            cur += 1
        elif d["date"] != today:       # today may still be empty
            break
    out = {"user": user, "days": [[d["date"], d["level"], d["count"]] for d in days], "total": total, "streak": cur, "best": best}
    json.dump(out, open(cache, "w"))
    return out


# ── steam: read the local library, fetch nothing ──
def vdf_pairs(text):
    return re.findall(r'"([^"]+)"\s+"([^"]*)"', text)


def steam():
    roots = [p for p in (os.path.join(HOME, ".local/share/Steam"), os.path.join(HOME, ".steam/steam"),
                         os.path.join(HOME, ".var/app/com.valvesoftware.Steam/.local/share/Steam")) if os.path.isdir(p)]
    if not roots:
        return {"installed": False, "games": []}
    root = os.path.realpath(roots[0])
    libs = {os.path.join(root, "steamapps")}
    for path in re.findall(r'"path"\s+"([^"]+)"', read(os.path.join(root, "steamapps/libraryfolders.vdf"))):
        libs.add(os.path.join(path.replace("\\\\", "/"), "steamapps"))
    last = {}
    for cfg in glob.glob(os.path.join(root, "userdata/*/config/localconfig.vdf")):
        t = read(cfg)
        for m in re.finditer(r'"(\d+)"\s*\{[^{}]*?"LastPlayed"\s+"(\d+)"', t):
            last[m.group(1)] = max(last.get(m.group(1), 0), int(m.group(2)))
    games = []
    skip = re.compile(r"Proton|Steam Linux Runtime|Steamworks|Redistributable", re.I)
    for lib in libs:
        for acf in glob.glob(os.path.join(lib, "appmanifest_*.acf")):
            kv = dict(vdf_pairs(read(acf)))
            app, name = kv.get("appid"), kv.get("name", "")
            if not app or skip.search(name):
                continue
            art = ""
            for pat in (f"appcache/librarycache/{app}/library_600x900.jpg", f"appcache/librarycache/{app}_library_600x900.jpg",
                        f"appcache/librarycache/{app}/*/library_600x900.jpg", f"appcache/librarycache/{app}/library_capsule.jpg"):
                hit = glob.glob(os.path.join(root, pat))
                if hit:
                    art = hit[0]
                    break
            hero = ""
            for pat in (f"appcache/librarycache/{app}/library_hero.jpg", f"appcache/librarycache/{app}_library_hero.jpg",
                        f"appcache/librarycache/{app}/*/library_hero.jpg"):
                hit = glob.glob(os.path.join(root, pat))
                if hit:
                    hero = hit[0]
                    break
            games.append({"id": app, "name": name, "art": art, "hero": hero, "last": last.get(app, 0)})
    games.sort(key=lambda g: (-g["last"], g["name"].lower()))
    return {"installed": True, "games": games[:40]}


# ── fetch ──
def fetch():
    osr = dict(re.findall(r'^(\w+)="?([^"\n]*)"?', read("/etc/os-release"), re.M))
    up = float(read("/proc/uptime", "0").split()[0] or 0)
    h, m = int(up // 3600), int(up % 3600 // 60)
    cpu = re.search(r"model name\s*:\s*(.+)", read("/proc/cpuinfo"))
    cpu = re.sub(r"\(R\)|\(TM\)|CPU|@.*|\d+th Gen", "", cpu.group(1)).strip() if cpu else ""
    cpu = re.sub(r"\s+", " ", cpu)
    gpus = []
    for l in run("lspci").splitlines():
        if re.search(r"VGA|3D controller", l):
            g = l.split(": ", 1)[1]
            b = re.search(r"\[([^\]]+)\]\s*(\(rev|$)", g)
            gpus.append(b.group(1) if b else re.sub(r"\(rev.*", "", g).strip())
    mem = dict(re.findall(r"^(\w+):\s+(\d+)", read("/proc/meminfo"), re.M))
    tot, avail = int(mem.get("MemTotal", 0)), int(mem.get("MemAvailable", 0))
    pk = len(run("pacman", "-Qq").split()) if shutil.which("pacman") else 0
    wm = "Hyprland" if os.environ.get("HYPRLAND_INSTANCE_SIGNATURE") else os.environ.get("XDG_CURRENT_DESKTOP", "")
    return {
        "user": os.environ.get("USER", ""), "host": read("/etc/hostname") or os.uname().nodename,
        "os": osr.get("PRETTY_NAME", "Linux"), "kernel": os.uname().release,
        "uptime": (f"{h}h " if h else "") + f"{m}m", "shell": os.path.basename(os.environ.get("SHELL", "")),
        "wm": wm, "cpu": cpu, "gpu": gpus, "memory": f"{(tot - avail) / 1048576:.1f} / {tot / 1048576:.1f} GiB",
        "packages": pk, "logo": osr.get("LOGO", ""),
    }


def main():
    a = sys.argv[1:]
    if not a:
        sys.exit(__doc__)
    if a[0] == "thermal":
        print(json.dumps(thermal()))
    elif a[0] == "github":
        print(json.dumps(github(a[1] if len(a) > 1 else "")))
    elif a[0] == "steam":
        print(json.dumps(steam()))
    elif a[0] == "fetch":
        print(json.dumps(fetch()))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
