#!/usr/bin/env python3
"""NullRoot-Shell: check the wallpaper folder for broken pictures.

  wallcheck.py [folder]            look only: list what's wrong
  wallcheck.py [folder] --fix      act on it: broken and damaged pictures go
                                   to the Trash, junk after a picture is trimmed
                                   off (the original goes to the Trash), and
                                   mislabelled ones get the right extension
  wallcheck.py [folder] --json     the result as JSON (for the shell)

What counts as wrong:
  broken      empty, not a picture at all (an HTML page saved as .jpg, ...),
              or it won't open
  junk        a good picture with extra data stuck after its end (common
              with some downloads and editors); it's trimmed, not deleted
  damaged     it opens but the data is cut off or corrupt (a half-finished
              download, a bad copy): the decoder reports errors
  mislabelled a good picture with the wrong extension (a PNG called .jpg);
              it isn't deleted, only renamed
Videos, text files and folders are left alone. The current wallpaper is never
touched. Nothing is deleted for good: everything goes to the Trash, so it
can be restored from there.

Needs ffmpeg (ffprobe) and file.
"""
import json
import os
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

PICS = {".jpg", ".jpeg", ".png", ".webp", ".bmp", ".gif", ".avif", ".tif", ".tiff", ".jxl"}
EXT_FOR = {"image/jpeg": ".jpg", "image/png": ".png", "image/webp": ".webp", "image/bmp": ".bmp",
           "image/gif": ".gif", "image/avif": ".avif", "image/tiff": ".tif", "image/jxl": ".jxl"}
SAME = {".jpeg": ".jpg", ".tiff": ".tif"}
STATE = os.path.expanduser("~/.local/state/quickshell/by-shell")


def mime(path):
    try:
        return subprocess.run(["file", "-b", "--mime-type", path], capture_output=True, text=True,
                              timeout=10).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return ""


def decode(path):
    """decode the whole picture; return (ok, first error line)"""
    try:
        r = subprocess.run(["ffmpeg", "-v", "error", "-nostdin", "-i", path, "-frames:v", "1", "-f", "null", "-"],
                           capture_output=True, text=True, timeout=60)
    except subprocess.TimeoutExpired:
        return False, "took too long to open"
    except OSError as e:
        return False, str(e)
    err = [l.strip() for l in r.stderr.splitlines() if l.strip()]
    if r.returncode != 0:
        return False, err[0] if err else "won't open"
    if err:
        return None, err[0]            # opened, but with errors
    return True, ""


def png_end(path):
    """where a PNG really ends (after IEND), if there's more after it"""
    try:
        with open(path, "rb") as f:
            d = f.read()
    except OSError:
        return None
    if not d.startswith(b"\x89PNG\r\n\x1a\n"):
        return None
    pos = 8
    while pos + 8 <= len(d):          # walk the chunks: length, type, data, crc
        n = int.from_bytes(d[pos:pos + 4], "big")
        kind = d[pos + 4:pos + 8]
        pos += 12 + n
        if kind == b"IEND":
            return pos if pos < len(d) else None
    return None


def check(path):
    name = os.path.basename(path)
    ext = os.path.splitext(name)[1].lower()
    out = {"file": name, "path": path}
    try:
        size = os.path.getsize(path)
    except OSError as e:
        return {**out, "problem": "broken", "why": str(e)}
    if size == 0:
        return {**out, "problem": "broken", "why": "empty file"}
    m = mime(path)
    if m and not m.startswith("image/"):
        return {**out, "problem": "broken", "why": f"not a picture ({m})"}
    ok, why = decode(path)
    if ok is False:
        return {**out, "problem": "broken", "why": why}
    if ok is None:
        end = png_end(path) if m == "image/png" else None
        if end:
            # the picture itself is whole; only what's after it is junk
            return {**out, "problem": "junk", "why": f"{(size - end) / 1048576:.1f} MB of extra data after the picture", "end": end}
        return {**out, "problem": "damaged", "why": why}
    right = EXT_FOR.get(m)
    if right and SAME.get(ext, ext) != right:
        return {**out, "problem": "mislabelled", "why": f"it's {m}, named {ext or 'without extension'}", "ext": right}
    return None


def current_wallpapers():
    """the wallpaper(s) in use, so they're never touched"""
    cur = set()
    if os.path.isdir(STATE):
        for d in os.listdir(STATE):
            try:
                with open(os.path.join(STATE, d, "wallpaper.json")) as f:
                    w = json.load(f)
            except (OSError, ValueError):
                continue
            for v in (w.values() if isinstance(w, dict) else []):
                if isinstance(v, str):
                    cur.add(os.path.realpath(v))
                elif isinstance(v, dict):
                    cur.update(os.path.realpath(x) for x in v.values() if isinstance(x, str))
    return cur


def trash(path):
    if shutil.which("gio") and subprocess.run(["gio", "trash", path], capture_output=True).returncode == 0:
        return True
    # by hand, the freedesktop way
    base = os.path.expanduser("~/.local/share/Trash")
    os.makedirs(os.path.join(base, "files"), exist_ok=True)
    os.makedirs(os.path.join(base, "info"), exist_ok=True)
    name = os.path.basename(path)
    dest, n = name, 1
    while os.path.exists(os.path.join(base, "files", dest)):
        stem, ext = os.path.splitext(name)
        dest, n = f"{stem}.{n}{ext}", n + 1
    import time, urllib.parse
    with open(os.path.join(base, "info", dest + ".trashinfo"), "w") as f:
        f.write(f"[Trash Info]\nPath={urllib.parse.quote(os.path.abspath(path))}\n"
                f"DeletionDate={time.strftime('%Y-%m-%dT%H:%M:%S')}\n")
    shutil.move(path, os.path.join(base, "files", dest))
    return True


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    fix, as_json = "--fix" in sys.argv, "--json" in sys.argv
    folder = os.path.expanduser(args[0] if args else "~/Pictures/Wallpapers")
    if not os.path.isdir(folder):
        print(f"No such folder: {folder}", file=sys.stderr)
        return 2
    for tool in ("ffmpeg", "file"):
        if not shutil.which(tool):
            print(f"Needs {tool}: sudo pacman -S {'ffmpeg' if tool == 'ffmpeg' else 'file'}", file=sys.stderr)
            return 2

    files = sorted(os.path.join(folder, f) for f in os.listdir(folder)
                   if os.path.isfile(os.path.join(folder, f)) and os.path.splitext(f)[1].lower() in PICS)
    with ThreadPoolExecutor(max_workers=os.cpu_count() or 4) as pool:
        found = [r for r in pool.map(check, files) if r]

    keep = current_wallpapers()
    for r in found:
        r["action"] = "none"
        if not fix:
            continue
        if os.path.realpath(r["path"]) in keep:
            r["action"] = "kept (it's your wallpaper now)"
        elif r["problem"] in ("broken", "damaged"):
            r["action"] = "trashed" if trash(r["path"]) else "couldn't trash"
        elif r["problem"] == "junk":
            tmp = r["path"] + ".nr-trim"
            with open(r["path"], "rb") as f:
                data = f.read(r["end"])
            with open(tmp, "wb") as f:
                f.write(data)
            ok, _ = decode(tmp)
            if ok is True and trash(r["path"]):
                os.replace(tmp, r["path"])
                r["action"] = "trimmed (the original is in the Trash)"
            else:
                os.remove(tmp)
                r["action"] = "left alone (trimming didn't make it clean)"
        elif r["problem"] == "mislabelled":
            stem = os.path.splitext(r["path"])[0]
            new = stem + r["ext"]
            if os.path.exists(new):
                r["action"] = "not renamed (" + os.path.basename(new) + " exists)"
            else:
                os.rename(r["path"], new)
                r["action"] = "renamed to " + os.path.basename(new)

    if as_json:
        print(json.dumps({"folder": folder, "checked": len(files), "found": found}))
        return 0
    print(f"Checked {len(files)} pictures in {folder}")
    if not found:
        print("All good: nothing broken.")
        return 0
    for kind in ("broken", "damaged", "junk", "mislabelled"):
        rows = [r for r in found if r["problem"] == kind]
        if rows:
            print(f"\n{kind} ({len(rows)})")
            for r in rows:
                print(f"  {r['file']}: {r['why']}" + (f"  → {r['action']}" if fix else ""))
    if not fix:
        print("\nNothing changed. Run with --fix to put broken and damaged ones in the Trash,"
              " trim junk off good pictures, and give mislabelled ones the right extension.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
