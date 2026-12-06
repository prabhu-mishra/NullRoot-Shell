#!/usr/bin/env python3
"""NullRoot-Shell themes you add yourself, from a git URL or a folder.

  usertheme.py list                 JSON list of installed themes
  usertheme.py install <git-url>    clone it into ~/.config/nullroot/themes/<id>
  usertheme.py remove <id>

A NullRoot theme folder has a theme.json:
  {"name": "Forest", "desc": "Moss and mist", "icon": "forest", "seed": "#6a9955",
   "dark": true, "scheme": "scheme-tonal-spot", "font": "Roboto", "rounding": 1.0,
   "barRadius": 16, "border": "comet", "wallpaper": "wallpaper.jpg"}
Every key but the wallpaper is optional. Folders made for other Hyprland
setups also work: without theme.json the accent colour is read from their
colors.toml / alacritty.toml / kitty.conf / hyprland.conf and the first
picture in backgrounds/ is the wallpaper.
"""
import json
import os
import re
import shutil
import subprocess
import sys

HOME = os.path.expanduser("~")
DIR = os.path.join(HOME, ".config", "nullroot", "themes")
PICS = (".png", ".jpg", ".jpeg", ".webp")
SCHEMES = {"scheme-content", "scheme-expressive", "scheme-fidelity", "scheme-fruit-salad", "scheme-monochrome",
           "scheme-neutral", "scheme-rainbow", "scheme-tonal-spot", "scheme-vibrant"}


def slug(s):
    return re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")[:40] or "theme"


def lum(hx):
    r, g, b = (int(hx[i:i + 2], 16) / 255 for i in (1, 3, 5))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def sat(hx):
    r, g, b = (int(hx[i:i + 2], 16) / 255 for i in (1, 3, 5))
    return max(r, g, b) - min(r, g, b)


def hexes(text):
    out = []
    for m in re.finditer(r"(?:#|0x|rgba?\()([0-9a-fA-F]{6})", text):
        out.append("#" + m.group(1).lower())
    return out


def guess(folder):
    """Accent + dark/light from another setup's colour files."""
    accent, bg = None, None
    for name in ("colors.toml", "alacritty.toml", "kitty.conf", "ghostty.conf", "hyprland.conf", "waybar.css", "walker.css"):
        p = os.path.join(folder, name)
        if not os.path.exists(p):
            continue
        t = open(p, errors="replace").read()
        m = re.search(r'^\s*accent\s*=\s*"?#?([0-9a-fA-F]{6})', t, re.M)
        if m and not accent:
            accent = "#" + m.group(1).lower()
        m = re.search(r'(?:^|\n)\s*(?:background|bg)\s*[=:]?\s*["\']?#?([0-9a-fA-F]{6})', t)
        if m and not bg:
            bg = "#" + m.group(1).lower()
        m = re.search(r'active_border\s*[=:]?.*?(?:rgba?\(|#|0x)([0-9a-fA-F]{6})', t) or \
            re.search(r'activeBorderColor\s*=.*?(?:rgba?\(|#|0x)([0-9a-fA-F]{6})', t)
        if m and not accent:
            accent = "#" + m.group(1).lower()
        m = re.search(r'^\s*(?:blue|color4)\s*[=:]?\s*["\']?#?([0-9a-fA-F]{6})', t, re.M)
        if m and not accent:
            accent = "#" + m.group(1).lower()
        if not accent:
            cands = [h for h in hexes(t) if sat(h) > 0.25 and 0.25 < lum(h) < 0.85]
            if cands:
                accent = max(cands, key=sat)
    return accent, (lum(bg) < 0.5 if bg else True)


def first_pic(folder):
    for sub in ("", "backgrounds", "wallpapers", "wallpaper"):
        d = os.path.join(folder, sub)
        if os.path.isdir(d):
            pics = sorted(f for f in os.listdir(d) if f.lower().endswith(PICS))
            if pics:
                return os.path.join(d, pics[0])
    return ""


def read(folder):
    ident = os.path.basename(folder)
    meta = {}
    p = os.path.join(folder, "theme.json")
    if os.path.exists(p):
        try:
            meta = json.load(open(p))
        except ValueError:
            meta = {}
    wall = os.path.join(folder, meta["wallpaper"]) if meta.get("wallpaper") else first_pic(folder)
    seed, dark = meta.get("seed"), meta.get("dark")
    if not seed or dark is None:
        g_seed, g_dark = guess(folder)
        seed = seed or g_seed
        dark = g_dark if dark is None else dark
    if not wall or not os.path.exists(wall):
        return None
    pretty = re.sub(r"^(omarchy|nullroot|hypr)-|-theme$", "", ident).replace("-", " ").title()
    return {
        "id": "user:" + ident, "user": True, "name": meta.get("name") or pretty,
        "desc": meta.get("desc") or "Added by you", "icon": meta.get("icon") or "palette",
        "seed": seed or "#6750a4", "dark": bool(dark),
        "scheme": meta.get("scheme") if meta.get("scheme") in SCHEMES else "scheme-tonal-spot",
        "font": meta.get("font") or "Roboto", "rounding": float(meta.get("rounding", 1.0)),
        "barRadius": float(meta.get("barRadius", 16)), "border": meta.get("border") or "comet",
        "wallpaper": wall, "folder": folder,
    }


def lst():
    if not os.path.isdir(DIR):
        return []
    out = []
    for n in sorted(os.listdir(DIR)):
        f = os.path.join(DIR, n)
        if os.path.isdir(f):
            t = read(f)
            if t:
                out.append(t)
    return out


def install(url):
    url = url.strip()
    if os.path.isdir(os.path.expanduser(url)):
        src = os.path.abspath(os.path.expanduser(url))
        dest = os.path.join(DIR, slug(os.path.basename(src)))
        os.makedirs(DIR, exist_ok=True)
        if os.path.exists(dest):
            shutil.rmtree(dest)
        shutil.copytree(src, dest)
    else:
        if not re.match(r"^(https://|git@)[\w.@:/~+-]+$", url):
            sys.exit("give a git URL, like https://github.com/someone/some-theme")
        name = slug(re.sub(r"\.git$", "", url.rstrip("/").split("/")[-1]))
        dest = os.path.join(DIR, name)
        os.makedirs(DIR, exist_ok=True)
        if os.path.exists(dest):
            shutil.rmtree(dest)
        r = subprocess.run(["git", "clone", "--depth", "1", "--", url, dest], capture_output=True, text=True)
        if r.returncode != 0:
            sys.exit("couldn't download it: " + (r.stderr.strip().split("\n")[-1] if r.stderr else "git failed"))
    t = read(dest)
    if not t:
        shutil.rmtree(dest, ignore_errors=True)
        sys.exit("that folder has no wallpaper picture, so it isn't a theme NullRoot can use")
    return t


def remove(ident):
    ident = ident.replace("user:", "")
    if not re.match(r"^[\w.-]+$", ident):
        sys.exit("bad id")
    shutil.rmtree(os.path.join(DIR, ident), ignore_errors=True)


def main():
    a = sys.argv[1:]
    if not a:
        sys.exit(__doc__)
    if a[0] == "list":
        print(json.dumps(lst()))
    elif a[0] == "install" and len(a) == 2:
        print(json.dumps(install(a[1])))
    elif a[0] == "remove" and len(a) == 2:
        remove(a[1])
        print("removed")
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
