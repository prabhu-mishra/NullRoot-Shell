#!/usr/bin/env python3
"""NullRoot-Shell: icon and cursor themes (Settings → Icons & cursor).

  looks.py list                      JSON: installed icon + cursor themes with
                                     preview pictures, what's in use, and a
                                     catalogue of themes you can install
  looks.py icons <theme>             use this icon theme everywhere
  looks.py cursor <theme> <size>     use this cursor theme everywhere (live)
  looks.py cmd <package> [aur]       the command that installs a theme package

Where a theme is set:
  icons   GTK (gsettings), KDE / Qt apps (kdeglobals, qt6ct, qt5ct)
  cursor  Hyprland right away (hyprctl setcursor), GTK (gsettings), X and
          other apps (~/.icons/default/index.theme), KDE apps (kcminputrc).
          NullRoot sets it again each time it starts, so it stays after a
          login.
Cursor pictures are made from the theme's own Xcursor files (read here, no
extra tools) and kept in ~/.cache/nullroot/looks/.
"""
import configparser
import json
import os
import re
import shutil
import struct
import subprocess
import sys
import zlib

HOME = os.path.expanduser("~")
DIRS = [os.path.join(HOME, ".local", "share", "icons"), os.path.join(HOME, ".icons"), "/usr/share/icons"]
CACHE = os.path.join(HOME, ".cache", "nullroot", "looks")
SKIP = {"default", "hicolor", "locolor"}
NAME = re.compile(r"^[A-Za-z0-9@._+-]+$")

# themes worth having, with the package that brings them (repo first, then the AUR)
CATALOGUE = [
    {"kind": "icons", "name": "Papirus", "pkg": "papirus-icon-theme", "aur": False, "about": "Flat and colourful, covers almost every app"},
    {"kind": "icons", "name": "Obsidian", "pkg": "obsidian-icon-theme", "aur": False, "about": "Faenza-style, dark and tidy"},
    {"kind": "icons", "name": "Breeze", "pkg": "breeze-icons", "aur": False, "about": "KDE's own, clean lines"},
    {"kind": "icons", "name": "Dracula", "pkg": "dracula-icons-git", "aur": True, "about": "The Dracula purple and pink"},
    {"kind": "icons", "name": "Tela Circle Dracula", "pkg": "tela-circle-icon-theme-dracula-git", "aur": True, "about": "Round app icons in Dracula colours"},
    {"kind": "cursor", "name": "Bibata", "pkg": "bibata-cursor-theme-bin", "aur": True, "about": "Smooth Material cursors, very popular"},
    {"kind": "cursor", "name": "Dracula", "pkg": "dracula-cursors-git", "aur": True, "about": "Dracula purple cursors"},
    {"kind": "cursor", "name": "Catppuccin Mocha", "pkg": "catppuccin-cursors-mocha", "aur": True, "about": "Soft pastel cursors, dark"},
    {"kind": "cursor", "name": "Catppuccin Latte", "pkg": "catppuccin-cursors-latte", "aur": True, "about": "Soft pastel cursors, light"},
    {"kind": "cursor", "name": "Capitaine", "pkg": "capitaine-cursors", "aur": False, "about": "macOS-like, crisp"},
    {"kind": "cursor", "name": "Vimix", "pkg": "vimix-cursors", "aur": False, "about": "Rounded, light"},
    {"kind": "cursor", "name": "Breeze", "pkg": "breeze-cursors", "aur": False, "about": "KDE's own"},
]

ICON_SAMPLES = [
    ["folder", "inode-directory"],
    ["user-home", "folder-home"],
    ["utilities-terminal", "terminal", "org.gnome.Terminal", "kitty"],
    ["internet-web-browser", "web-browser", "firefox", "org.mozilla.firefox"],
    ["accessories-text-editor", "text-editor", "org.gnome.TextEditor", "kate"],
    ["preferences-system", "systemsettings", "org.gnome.Settings", "preferences-desktop"],
    ["multimedia-audio-player", "audio-x-generic", "rhythmbox"],
    ["image-viewer", "eog", "org.gnome.eog", "image-x-generic"],
]
CURSOR_SAMPLES = [["left_ptr", "default", "arrow"], ["hand2", "pointer", "hand1"], ["xterm", "text", "ibeam"], ["watch", "wait", "progress"]]


# ── finding themes ──
def read_index(path):
    cp = configparser.ConfigParser(strict=False, interpolation=None)
    cp.optionxform = str
    try:
        cp.read(path, encoding="utf-8")
    except (configparser.Error, UnicodeDecodeError):
        return {}
    return dict(cp["Icon Theme"]) if cp.has_section("Icon Theme") else {}


def themes():
    seen = {}
    for base in DIRS:
        if not os.path.isdir(base):
            continue
        for t in sorted(os.listdir(base)):
            root = os.path.join(base, t)
            if t in SKIP or t in seen or not os.path.isdir(root):
                continue
            idx = read_index(os.path.join(root, "index.theme"))
            has_cursors = os.path.isdir(os.path.join(root, "cursors"))
            # hidden themes stay out of the list, except GNOME's default (Adwaita hides itself)
            has_icons = bool(idx.get("Directories", "").strip()) and (idx.get("Hidden", "").lower() != "true" or t == "Adwaita")
            if not (has_cursors or has_icons):
                continue
            seen[t] = {"id": t, "name": idx.get("Name", t) or t, "root": root,
                       "icons": has_icons, "cursors": has_cursors, "comment": idx.get("Comment", "")}
    return list(seen.values())


def icon_dirs(root):
    """the theme's folders, best size first (48 or scalable, then near it)"""
    idx = read_index(os.path.join(root, "index.theme"))
    out = []
    for d in [x.strip() for x in idx.get("Directories", "").split(",") if x.strip()]:
        full = os.path.join(root, d)
        if not os.path.isdir(full):
            continue
        m = re.search(r"(\d+)", d)
        size = 48 if "scalable" in d else int(m.group(1)) if m else 32
        out.append((abs(size - 48) + (0 if size >= 32 else 100), full))
    return [p for _, p in sorted(out)]


def icon_samples(root):
    dirs = icon_dirs(root)
    found = []
    for names in ICON_SAMPLES:
        hit = None
        # full-colour icons first; themes like Adwaita only have -symbolic ones
        for d in dirs + [None]:
            if d is None:
                for d2 in dirs:
                    for n in names:
                        p = os.path.join(d2, n + "-symbolic.svg")
                        if os.path.exists(p):
                            hit = os.path.realpath(p)
                            break
                    if hit:
                        break
                break
            for n in names:
                for ext in (".svg", ".png"):
                    p = os.path.join(d, n + ext)
                    if os.path.exists(p):
                        hit = os.path.realpath(p)
                        break
                if hit:
                    break
            if hit:
                break
        if hit:
            found.append(hit)
    return found[:6]


# ── cursor pictures from Xcursor files ──
def xcursor_png(src, dest, want=48):
    """the frame nearest `want` px of an Xcursor file, written as a PNG"""
    try:
        with open(src, "rb") as f:
            data = f.read()
    except OSError:
        return False
    if data[:4] != b"Xcur":
        return False
    _, _, ntoc = struct.unpack_from("<III", data, 4)
    best = None
    for i in range(min(ntoc, 512)):
        typ, sub, pos = struct.unpack_from("<III", data, 16 + i * 12)
        if typ == 0xFFFD0002 and (best is None or abs(sub - want) < abs(best[0] - want)):
            best = (sub, pos)
    if not best:
        return False
    pos = best[1]
    _, typ, _, _, w, h, _, _, _ = struct.unpack_from("<IIIIIIIII", data, pos)
    if typ != 0xFFFD0002 or not (0 < w <= 512 and 0 < h <= 512):
        return False
    px = data[pos + 36:pos + 36 + w * h * 4]
    rows = []
    for y in range(h):
        row = bytearray([0])
        for x in range(w):
            b, g, r, a = px[(y * w + x) * 4:(y * w + x) * 4 + 4]
            if a and a < 255:       # stored premultiplied
                r, g, b = min(255, r * 255 // a), min(255, g * 255 // a), min(255, b * 255 // a)
            row += bytes((r, g, b, a))
        rows.append(bytes(row))

    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body) & 0xFFFFFFFF)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) \
        + chunk(b"IDAT", zlib.compress(b"".join(rows), 6)) + chunk(b"IEND", b"")
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    with open(dest, "wb") as f:
        f.write(png)
    return True


def cursor_samples(theme):
    out = []
    for names in CURSOR_SAMPLES:
        for n in names:
            src = os.path.join(theme["root"], "cursors", n)
            if not os.path.exists(src):
                continue
            dest = os.path.join(CACHE, theme["id"], n + ".png")
            try:
                fresh = os.path.getmtime(dest) >= os.path.getmtime(os.path.realpath(src))
            except OSError:
                fresh = False
            if fresh or xcursor_png(src, dest):
                out.append(dest)
                break
    return out


# ── what's in use ──
def gget(key):
    try:
        r = subprocess.run(["gsettings", "get", "org.gnome.desktop.interface", key], capture_output=True, text=True, timeout=5)
        return r.stdout.strip().strip("'")
    except (OSError, subprocess.TimeoutExpired):
        return ""


def installed_packages():
    try:
        return set(subprocess.run(["pacman", "-Qq"], capture_output=True, text=True, timeout=20).stdout.split())
    except (OSError, subprocess.TimeoutExpired):
        return set()


def cmd_list():
    ts = themes()
    have = installed_packages()
    out = {
        "icons": [{"id": t["id"], "name": t["name"], "samples": icon_samples(t["root"])} for t in ts if t["icons"]],
        "cursors": [{"id": t["id"], "name": t["name"], "samples": cursor_samples(t)} for t in ts if t["cursors"]],
        "current": {"icons": gget("icon-theme"), "cursor": gget("cursor-theme"), "size": int(gget("cursor-size") or 24)},
        "catalogue": [dict(c, installed=c["pkg"] in have) for c in CATALOGUE],
        "helper": bool(shutil.which("yay") or shutil.which("paru")),
    }
    # drop icon themes with nothing to show (cursor-only themes that also list folders)
    out["icons"] = [t for t in out["icons"] if t["samples"]]
    print(json.dumps(out))


# ── setting them ──
def write_ini(path, section, kv):
    cp = configparser.ConfigParser(strict=False, interpolation=None)
    cp.optionxform = str
    if os.path.exists(path):
        try:
            cp.read(path)
        except configparser.Error:
            pass
    if not cp.has_section(section):
        cp.add_section(section)
    for k, v in kv.items():
        cp.set(section, k, v)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".nr-tmp"
    with open(tmp, "w") as f:
        cp.write(f, space_around_delimiters=False)
    os.replace(tmp, path)


def gset(key, value):
    subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", key, value], capture_output=True)


def known(theme, kind):
    return any(t["id"] == theme and t[kind] for t in themes())


def cmd_icons(theme):
    if not NAME.match(theme) or not known(theme, "icons"):
        sys.exit(f"no icon theme called {theme}")
    gset("icon-theme", theme)
    write_ini(os.path.join(HOME, ".config", "kdeglobals"), "Icons", {"Theme": theme})
    for ct in ("qt6ct", "qt5ct"):
        conf = os.path.join(HOME, ".config", ct, ct + ".conf")
        if os.path.exists(conf) or shutil.which(ct):
            write_ini(conf, "Appearance", {"icon_theme": theme})
    print(json.dumps({"ok": True, "icons": theme}))


def cmd_cursor(theme, size):
    if not NAME.match(theme) or not known(theme, "cursors"):
        sys.exit(f"no cursor theme called {theme}")
    size = max(16, min(96, int(size)))
    subprocess.run(["hyprctl", "setcursor", theme, str(size)], capture_output=True)
    gset("cursor-theme", theme)
    gset("cursor-size", str(size))
    # X apps and anything that reads the "default" theme
    d = os.path.join(HOME, ".icons", "default")
    idx = os.path.join(d, "index.theme")
    if os.path.exists(idx) and "NullRoot" not in open(idx, errors="replace").read() and not os.path.exists(idx + ".nullroot-backup"):
        shutil.copy(idx, idx + ".nullroot-backup")
    os.makedirs(d, exist_ok=True)
    with open(idx, "w") as f:
        f.write(f"# written by NullRoot (Settings → Icons & cursor)\n[Icon Theme]\nName=Default\nComment=NullRoot\nInherits={theme}\n")
    write_ini(os.path.join(HOME, ".config", "kcminputrc"), "Mouse", {"cursorTheme": theme, "cursorSize": str(size)})
    print(json.dumps({"ok": True, "cursor": theme, "size": size}))


def cmd_pkg(pkg, aur):
    if pkg not in {c["pkg"] for c in CATALOGUE}:
        sys.exit("not in the catalogue")
    helper = shutil.which("yay") or shutil.which("paru")
    if aur:
        print(f"{helper} -S --needed {pkg}" if helper else f"echo 'This one is in the AUR: install paru or yay first (Settings → System)'; false")
    else:
        print(f"sudo pacman -S --needed {pkg}")


def main():
    a = sys.argv[1:]
    if not a or a[0] == "list":
        cmd_list()
    elif a[0] == "icons" and len(a) == 2:
        cmd_icons(a[1])
    elif a[0] == "cursor" and len(a) >= 2:
        cmd_cursor(a[1], a[2] if len(a) > 2 else 24)
    elif a[0] == "cmd" and len(a) >= 2:
        cmd_pkg(a[1], len(a) > 2 and a[2] == "aur")
    else:
        print(__doc__)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
