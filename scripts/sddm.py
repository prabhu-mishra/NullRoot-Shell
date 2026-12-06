#!/usr/bin/env python3
"""NullRoot-Shell: the SDDM login screen (Settings → Lock screen → Login screen).

  sddm.py state              JSON: installed?, can we write it?, the sudo line to install
  sddm.py sync '<options>'   write wallpaper, colours and options into the installed theme
  sddm.py test '<options>'   show it in a window (sddm-greeter --test-mode), nothing installed

options (JSON): background ("wallpaper" or a picture's path), wallpaper (the
current one), blur, dim, clock ("stacked" | "line"), clock24h, seconds,
greeting, power, font, colors (path to NullRoot's colors.json).
"""
import configparser
import filecmp
import json
import os
import shutil
import subprocess
import sys

HOME = os.path.expanduser("~")
HERE = os.path.dirname(os.path.realpath(__file__))
SRC = os.path.realpath(os.path.join(HERE, "..", "system", "sddm", "nullroot"))
DATA = "/var/lib/nullroot-sddm"
THEME = os.path.join(DATA, "theme")
LINK = "/usr/share/sddm/themes/nullroot"
CONF = "/etc/sddm.conf.d/nullroot.conf"
TEST = os.path.join(HOME, ".cache", "nullroot", "sddm-test")
FILES = ("Main.qml", "metadata.desktop", "theme.conf")
COLOURS = {   # theme.conf key: NullRoot colour role
    "primary": "primary", "onPrimary": "colOnPrimary", "primaryContainer": "primaryContainer",
    "onPrimaryContainer": "colOnPrimaryContainer", "tertiary": "tertiary", "surface": "surface",
    "surfaceHigh": "surfaceContainerHigh", "surfaceHighest": "surfaceContainerHighest",
    "onSurface": "colOnSurface", "onSurfaceVariant": "colOnSurfaceVariant", "outline": "outline",
    "error": "errorColor",
}


def say(ok, msg, **extra):
    print(json.dumps({"ok": ok, "msg": msg, **extra}))
    sys.exit(0 if ok else 1)


def installed():
    try:
        cp = configparser.ConfigParser()
        cp.read(CONF)
        current = cp.get("Theme", "Current", fallback="")
    except configparser.Error:
        current = ""
    return os.path.islink(LINK) and os.path.realpath(LINK) == THEME and current == "nullroot"


def background(opts, into):
    """the picture, made small enough to load fast, as background.jpg"""
    src = opts.get("background") or "wallpaper"
    if src == "wallpaper":
        src = opts.get("wallpaper", "")
    src = os.path.expanduser(src)
    out = os.path.join(into, "background.jpg")
    if not src or not os.path.isfile(src):
        return False
    magick = shutil.which("magick") or shutil.which("convert")
    if magick:
        r = subprocess.run([magick, src + "[0]", "-resize", "2560x1440^>", "-quality", "88", out + ".tmp.jpg"],
                           capture_output=True, timeout=60)
        if r.returncode == 0:
            os.replace(out + ".tmp.jpg", out)
            return True
    if shutil.which("ffmpeg"):
        r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-frames:v", "1",
                            "-vf", "scale='min(2560,iw)':-2", out + ".tmp.jpg"], capture_output=True, timeout=60)
        if r.returncode == 0:
            os.replace(out + ".tmp.jpg", out)
            return True
    shutil.copyfile(src, out)          # SDDM's Image reads it by content, not by name
    return True


def write(opts, into):
    os.makedirs(into, exist_ok=True)
    # the theme itself, when NullRoot has a newer one
    for f in FILES:
        s, d = os.path.join(SRC, f), os.path.join(into, f)
        if not os.path.exists(d) or not filecmp.cmp(s, d, shallow=False):
            shutil.copyfile(s, d + ".tmp")
            os.replace(d + ".tmp", d)
    have_bg = background(opts, into)
    try:
        with open(opts.get("colors", "")) as f:
            roles = json.load(f)
    except (OSError, ValueError):
        roles = {}
    lines = ["[General]", "# written by NullRoot (Settings → Lock screen → Login screen)"]
    if have_bg:
        lines.append("background=background.jpg")
    for k in ("blur", "dim", "clock", "font"):
        if k in opts:
            lines.append(f"{k}={opts[k]}")
    for k in ("clock24h", "seconds", "greeting", "power", "dark"):
        if k in opts:
            lines.append(f"{k}={'true' if opts[k] else 'false'}")
    for key, role in COLOURS.items():
        v = roles.get(role)
        if isinstance(v, str) and v.startswith("#"):
            lines.append(f"{key}={v[:7]}")
    tmp = os.path.join(into, "theme.conf.user.tmp")
    with open(tmp, "w") as f:
        f.write("\n".join(lines) + "\n")
    os.chmod(tmp, 0o644)
    os.replace(tmp, os.path.join(into, "theme.conf.user"))
    for f in os.listdir(into):
        try:
            os.chmod(os.path.join(into, f), 0o644)
        except OSError:
            pass


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    cmd = sys.argv[1]
    opts = {}
    if len(sys.argv) > 2:
        try:
            opts = json.loads(sys.argv[2])
        except ValueError:
            say(False, "Bad options")
    if cmd == "state":
        inst = installed()
        print(json.dumps({
            "sddm": bool(shutil.which("sddm")),
            "greeter": shutil.which("sddm-greeter-qt6") or "",
            "installed": inst,
            "writable": os.access(THEME, os.W_OK),
            "installLine": f"sudo sh '{os.path.join(HERE, 'sddm-install.sh')}' install {os.environ.get('USER', '')}",
            "removeLine": f"sudo sh '{os.path.join(HERE, 'sddm-install.sh')}' remove",
        }))
        return
    if cmd == "sync":
        if not installed():
            say(False, "The NullRoot login screen isn't installed")
        if not os.access(THEME, os.W_OK):
            say(False, f"Can't write to {THEME}: install it again")
        write(opts, THEME)
        say(True, "Login screen updated")
    if cmd == "test":
        greeter = shutil.which("sddm-greeter-qt6") or shutil.which("sddm-greeter")
        if not greeter:
            say(False, "SDDM isn't installed")
        write(opts, TEST)
        subprocess.Popen([greeter, "--test-mode", "--theme", TEST],
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        say(True, "Showing it in a window. Close it with your close-window key; it won't log you in.")
    sys.exit(__doc__)


if __name__ == "__main__":
    main()
