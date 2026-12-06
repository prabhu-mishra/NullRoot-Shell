#!/usr/bin/env python3
"""NullRoot-Shell: your accounts in one place (Settings → Accounts).

  accounts.py state                         JSON: drives, Claude profiles, GitHub, git identities
  accounts.py drive-add <name>              log in to a Google Drive (in a terminal), then mount it
  accounts.py drive-on <name> | drive-off <name>
  accounts.py drive-remove <name>           unmount, forget the login (files on Drive stay)
  accounts.py drive-about <name>            JSON: used / total space
  accounts.py drive-backup-add <name> <folder> | drive-backup-remove <name> <folder>
  accounts.py backup                        copy every backup folder up (the timer runs this)
  accounts.py drives-stop | drives-start    all mounts off / back on (lock screen)
  accounts.py claude-add <name> | claude-remove <id> | claude-open <id> [folder]
  accounts.py gh-switch <user> | gh-add | gh-remove <user>
  accounts.py git-global <name> <email>
  accounts.py git-rule-add <folder> <name> <email> | git-rule-remove <folder>

Google Drive goes through rclone: each drive is an rclone remote, mounted at
~/Drives/<name> by a systemd user service, so it's back after every boot with
no login. Logins stay in rclone's own config (0600). Claude profiles are
separate CLAUDE_CONFIG_DIRs; we only look at whether one is logged in, never
at what's inside. Everything prints one line of JSON: {"ok", "msg"}.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import time

HOME = os.path.expanduser("~")
CONF = os.environ.get("XDG_CONFIG_HOME") or os.path.join(HOME, ".config")
DATA = os.environ.get("XDG_DATA_HOME") or os.path.join(HOME, ".local", "share")
NR = os.path.join(CONF, "nullroot")
STORE = os.path.join(NR, "accounts.json")
DRIVES = os.path.join(HOME, "Drives")
UNITS = os.path.join(CONF, "systemd", "user")
APPS = os.path.join(DATA, "applications")
HERE = os.path.dirname(os.path.realpath(__file__))
RCLONE = shutil.which("rclone") or ""
NAME_OK = re.compile(r"^[A-Za-z0-9][A-Za-z0-9 _-]{0,30}$")


def run(args, timeout=20, **kw):
    try:
        r = subprocess.run(args, capture_output=True, text=True, timeout=timeout, **kw)
        return r.returncode, (r.stdout + r.stderr).strip()
    except subprocess.TimeoutExpired:
        return 1, "took too long"
    except OSError as e:
        return 1, str(e)


def say(ok, msg, **extra):
    print(json.dumps({"ok": ok, "msg": msg, **extra}))
    sys.exit(0 if ok else 1)


def load():
    try:
        with open(STORE) as f:
            d = json.load(f)
    except (OSError, ValueError):
        d = {}
    d.setdefault("drives", {})
    d.setdefault("claude", [])
    return d


def save(d):
    os.makedirs(NR, exist_ok=True)
    tmp = STORE + ".tmp"
    with open(tmp, "w") as f:
        json.dump(d, f, indent=2)
    os.chmod(tmp, 0o600)
    os.replace(tmp, STORE)


def slug(name):
    return re.sub(r"[^A-Za-z0-9_-]+", "-", name.strip()).strip("-") or "drive"


# ── Google Drive ────────────────────────────────────────────────────────────
def remotes():
    if not RCLONE:
        return {}
    code, out = run([RCLONE, "config", "dump"], 10)
    try:
        return json.loads(out) if code == 0 else {}
    except ValueError:
        return {}


def unit(name):
    return f"nullroot-drive@{name}.service"


def mounted(path):
    try:
        with open("/proc/mounts") as f:
            return any(line.split()[1] == path for line in f)
    except OSError:
        return False


def write_units():
    """the mount service (one per drive) and the backup timer"""
    os.makedirs(UNITS, exist_ok=True)
    mount = f"""[Unit]
Description=NullRoot: Google Drive %i at ~/Drives/%i
After=network-online.target
Wants=network-online.target

[Service]
Type=notify
ExecStartPre=/usr/bin/mkdir -p %h/Drives/%i
ExecStart={RCLONE} mount %i: %h/Drives/%i --vfs-cache-mode full --vfs-cache-max-size 2G --dir-cache-time 5m --poll-interval 1m --drive-export-formats docx,xlsx,pptx,svg
ExecStop=/usr/bin/fusermount3 -uz %h/Drives/%i
Restart=on-failure
RestartSec=20

[Install]
WantedBy=default.target
"""
    backup = f"""[Unit]
Description=NullRoot: copy your backup folders to Google Drive

[Service]
Type=oneshot
ExecStart=/usr/bin/python3 -I {os.path.join(HERE, "accounts.py")} backup
"""
    timer = """[Unit]
Description=NullRoot: Google Drive backups every 30 minutes

[Timer]
OnBootSec=5min
OnUnitActiveSec=30min
Persistent=true

[Install]
WantedBy=timers.target
"""
    for name, text in (("nullroot-drive@.service", mount), ("nullroot-drive-backup.service", backup),
                       ("nullroot-drive-backup.timer", timer)):
        p = os.path.join(UNITS, name)
        old = open(p).read() if os.path.exists(p) else ""
        if old != text:
            with open(p, "w") as f:
                f.write(text)
    run(["systemctl", "--user", "daemon-reload"])


def places(name, add):
    """the drive in Dolphin's side list (and GTK file choosers)"""
    path = os.path.join(DRIVES, name)
    href = "file://" + path
    xbel = os.path.join(DATA, "user-places.xbel")
    if os.path.exists(xbel):
        # plain text edits, so the rest of KDE's file stays exactly as it was
        try:
            text = open(xbel, encoding="utf-8").read()
            mine = re.compile(r'\s*<bookmark href="' + re.escape(href) + r'">.*?</bookmark>', re.S)
            had = bool(mine.search(text))
            if add and not had and "</xbel>" in text:
                entry = (f'\n <bookmark href="{href}">\n  <title>{name}</title>\n  <info>\n'
                         '   <metadata owner="http://freedesktop.org">\n    <bookmark:icon name="folder-gdrive"/>\n'
                         '   </metadata>\n  </info>\n </bookmark>')
                i = text.rindex("</xbel>")
                text = text[:i].rstrip() + entry + "\n" + text[i:]
            elif not add and had:
                text = mine.sub("", text)
            else:
                text = None
            if text is not None:
                tmp = xbel + ".nullroot-tmp"
                with open(tmp, "w", encoding="utf-8") as f:
                    f.write(text)
                os.replace(tmp, xbel)
        except (OSError, ValueError):
            pass
    gtk = os.path.join(CONF, "gtk-3.0", "bookmarks")
    try:
        lines = open(gtk).read().splitlines() if os.path.exists(gtk) else []
        lines = [l for l in lines if l.split(" ")[0] != href]
        if add:
            lines.append(f"{href} {name}")
        os.makedirs(os.path.dirname(gtk), exist_ok=True)
        with open(gtk, "w") as f:
            f.write("\n".join(lines) + ("\n" if lines else ""))
    except OSError:
        pass


def drive_on(name):
    write_units()
    os.makedirs(os.path.join(DRIVES, name), exist_ok=True)
    code, out = run(["systemctl", "--user", "enable", "--now", unit(name)], 40)
    places(name, True)
    d = load()
    d["drives"].setdefault(name, {"backups": []})["on"] = True
    save(d)
    return code, out


def drive_off(name, remember=True):
    code, out = run(["systemctl", "--user", "disable", "--now", unit(name)], 30)
    if remember:
        d = load()
        d["drives"].setdefault(name, {"backups": []})["on"] = False
        save(d)
    return code, out


def drives_state():
    d = load()
    res = []
    for name, r in remotes().items():
        if r.get("type") != "drive":
            continue
        path = os.path.join(DRIVES, name)
        info = d["drives"].get(name, {})
        res.append({"name": name, "path": path, "mounted": mounted(path),
                    "on": info.get("on", True), "backups": info.get("backups", []),
                    "lastBackup": info.get("lastBackup", 0), "backupError": info.get("backupError", "")})
    return res


# ── Claude profiles ─────────────────────────────────────────────────────────
def claude_bin():
    """the shell's PATH often lacks ~/.local/bin, where Claude Code installs itself"""
    for c in (shutil.which("claude"), os.path.join(HOME, ".local", "bin", "claude"), os.path.join(HOME, ".claude", "local", "claude")):
        if c and os.access(c, os.X_OK):
            return c
    return ""


def claude_dir(pid):
    return os.path.join(HOME, ".claude") if pid == "main" else os.path.join(NR, "claude", pid)


def claude_logged_in(pid):
    """only whether a login is there; what's in it isn't ours to read"""
    d = claude_dir(pid)
    return os.path.exists(os.path.join(d, ".credentials.json"))


def claude_state():
    d = load()
    profiles = [{"id": "main", "name": "Main", "dir": claude_dir("main"), "main": True}]
    profiles += [dict(p, dir=claude_dir(p["id"]), main=False) for p in d["claude"]]
    for p in profiles:
        p["loggedIn"] = claude_logged_in(p["id"])
    return {"installed": bool(claude_bin()), "profiles": profiles}


def claude_entry(p):
    """a launcher entry: Claude (Work)"""
    os.makedirs(APPS, exist_ok=True)
    path = os.path.join(APPS, f"nullroot-claude-{p['id']}.desktop")
    with open(path, "w") as f:
        f.write(f"""[Desktop Entry]
Type=Application
Name=Claude ({p['name']})
Comment=Claude Code with your {p['name']} account
Icon=utilities-terminal
Exec=python3 -I {os.path.join(HERE, "accounts.py")} claude-open {p['id']}
Terminal=false
Categories=Development;
""")


# ── GitHub ──────────────────────────────────────────────────────────────────
def gh_state():
    if not shutil.which("gh"):
        return {"installed": False, "accounts": []}
    code, out = run(["gh", "auth", "status", "--json", "hosts"], 15)
    accts = []
    try:
        for host, lst in json.loads(out).get("hosts", {}).items():
            for a in lst:
                accts.append({"host": host, "user": a.get("login", ""), "active": bool(a.get("active")),
                              "ok": a.get("state") == "success"})
    except ValueError:
        pass
    return {"installed": True, "accounts": accts}


# ── git identity ────────────────────────────────────────────────────────────
GITDIR = os.path.join(NR, "git")


def git_get(*args):
    code, out = run(["git", "config", "--global"] + list(args), 5)
    return out if code == 0 else ""


def git_state():
    rules = []
    code, out = run(["git", "config", "--global", "--get-regexp", r"^includeif\.gitdir:.*\.path$"], 5)
    for line in out.splitlines() if code == 0 else []:
        key, _, path = line.partition(" ")
        if not path.startswith(GITDIR):
            continue                              # someone else's include: leave it alone
        folder = key[len("includeif.gitdir:"):-len(".path")]
        c1, name = run(["git", "config", "--file", path, "user.name"], 5)
        c2, email = run(["git", "config", "--file", path, "user.email"], 5)
        rules.append({"folder": folder, "name": name if c1 == 0 else "", "email": email if c2 == 0 else ""})
    return {"name": git_get("user.name"), "email": git_get("user.email"), "rules": rules}


def folder_key(folder):
    folder = os.path.expanduser(folder.strip())
    if folder.startswith(HOME):
        folder = "~" + folder[len(HOME):]
    return folder.rstrip("/") + "/"


def terminal(cmd):
    """run a shell line in your terminal, kept open at the end"""
    subprocess.Popen([os.path.join(HERE, "nr-open"), "terminal", "-e", "sh", "-c",
                      cmd + "; echo; read -p 'Press Enter to close' _"],
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    cmd, a = sys.argv[1], sys.argv[2:]

    if cmd == "state":
        print(json.dumps({"rclone": RCLONE, "drives": drives_state() if RCLONE else [],
                          "claude": claude_state(), "github": gh_state(), "git": git_state()}))
        return

    # ── drives ──
    if cmd.startswith("drive") and not RCLONE:
        say(False, "rclone isn't installed: sudo pacman -S rclone")
    if cmd == "drive-add" and len(a) == 1:
        name = a[0].strip()
        if not NAME_OK.match(name):
            say(False, "Use letters, numbers, spaces, - or _ (up to 30)")
        name = slug(name)
        if name in remotes():
            say(False, f"There's already a drive called {name}")
        me = os.path.join(HERE, "accounts.py")
        terminal(f"echo 'Log in to the Google account for “{name}” in your browser.'; echo; "
                 f"'{RCLONE}' config create '{name}' drive scope=drive && "
                 f"python3 -I '{me}' drive-on '{name}' && echo && echo 'Done: it is at ~/Drives/{name}'")
        say(True, "Log in in the browser that opens (the terminal tells you how it goes)")
    if cmd == "drive-on" and len(a) == 1:
        code, out = drive_on(a[0])
        say(code == 0, f"{a[0]} is at ~/Drives/{a[0]}" if code == 0 else out)
    if cmd == "drive-off" and len(a) == 1:
        code, out = drive_off(a[0])
        say(code == 0, f"{a[0]} disconnected" if code == 0 else out)
    if cmd == "drive-remove" and len(a) == 1:
        name = a[0]
        drive_off(name, remember=False)
        places(name, False)
        run([RCLONE, "config", "delete", name])
        try:
            os.rmdir(os.path.join(DRIVES, name))        # only if empty (it is, once unmounted)
        except OSError:
            pass
        d = load()
        d["drives"].pop(name, None)
        save(d)
        say(True, f"{name} removed from this PC. Its files are still on Google Drive.")
    if cmd == "drive-about" and len(a) == 1:
        code, out = run([RCLONE, "about", a[0] + ":", "--json"], 30)
        try:
            j = json.loads(out)
            say(True, "", used=j.get("used", 0), total=j.get("total", 0), trashed=j.get("trashed", 0))
        except ValueError:
            say(False, out.splitlines()[-1] if out else "Couldn't reach it")
    if cmd in ("drive-backup-add", "drive-backup-remove") and len(a) == 2:
        name, folder = a[0], os.path.realpath(os.path.expanduser(a[1]))
        d = load()
        info = d["drives"].setdefault(name, {"backups": []})
        b = info.setdefault("backups", [])
        if cmd == "drive-backup-add":
            if not os.path.isdir(folder):
                say(False, "That isn't a folder")
            if folder.startswith(DRIVES + os.sep):
                say(False, "That folder is already on a drive")
            if folder not in b:
                b.append(folder)
        elif folder in b:
            b.remove(folder)
        save(d)
        write_units()
        anyb = any(x.get("backups") for x in d["drives"].values())
        run(["systemctl", "--user", "enable" if anyb else "disable", "--now", "nullroot-drive-backup.timer"], 20)
        if cmd == "drive-backup-add":
            subprocess.Popen(["systemctl", "--user", "start", "nullroot-drive-backup.service"],
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        say(True, f"{os.path.basename(folder)} is copied to {name} every 30 minutes" if cmd == "drive-backup-add" else "Stopped copying it")
    if cmd == "backup":
        # one way, up only: new and changed files go to Drive, nothing is deleted there
        d = load()
        for name, info in d["drives"].items():
            errs = []
            for folder in info.get("backups", []):
                if not os.path.isdir(folder):
                    continue
                dest = f"{name}:NullRoot backups/{os.path.basename(folder.rstrip('/'))}"
                code, out = run([RCLONE, "copy", folder, dest, "--exclude", ".git/**", "--exclude", "node_modules/**"], 3600)
                if code:
                    errs.append(out.splitlines()[-1] if out else "failed")
            if info.get("backups"):
                info["lastBackup"] = int(time.time())
                info["backupError"] = "; ".join(errs)
        save(d)
        say(True, "Backed up")
    if cmd in ("drives-stop", "drives-start"):
        for dr in drives_state():
            if dr["on"]:
                run(["systemctl", "--user", "stop" if cmd == "drives-stop" else "start", unit(dr["name"])], 30)
        say(True, "")

    # ── Claude ──
    if cmd == "claude-add" and len(a) == 1:
        name = a[0].strip()
        if not NAME_OK.match(name):
            say(False, "Use letters, numbers, spaces, - or _ (up to 30)")
        d = load()
        pid = slug(name).lower()
        if pid == "main" or any(p["id"] == pid for p in d["claude"]):
            say(False, f"There's already a profile called {name}")
        p = {"id": pid, "name": name}
        d["claude"].append(p)
        save(d)
        os.makedirs(claude_dir(pid), mode=0o700, exist_ok=True)
        claude_entry(p)
        say(True, f"Claude ({name}) is ready. Open it and log in once with /login.", id=pid)
    if cmd == "claude-remove" and len(a) == 1:
        d = load()
        d["claude"] = [p for p in d["claude"] if p["id"] != a[0]]
        save(d)
        try:
            os.remove(os.path.join(APPS, f"nullroot-claude-{a[0]}.desktop"))
        except OSError:
            pass
        # its folder (login, history) stays, in case you want it back
        say(True, "Removed. Its login and history stay in ~/.config/nullroot/claude/" + a[0])
    if cmd == "claude-open" and len(a) >= 1:
        pid = a[0]
        folder = os.path.expanduser(a[1]) if len(a) > 1 else HOME
        claude = claude_bin() or "claude"
        env = "" if pid == "main" else f"CLAUDE_CONFIG_DIR='{claude_dir(pid)}' "
        subprocess.Popen([os.path.join(HERE, "nr-open"), "terminal", "-e", "sh", "-c",
                          f"cd '{folder}' && {env}exec '{claude}'"],
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        say(True, "")

    # ── GitHub ──
    if cmd == "gh-switch" and len(a) == 1:
        code, out = run(["gh", "auth", "switch", "-h", "github.com", "-u", a[0]], 15)
        if code == 0:
            run(["gh", "auth", "setup-git"], 10)
        say(code == 0, f"GitHub: now {a[0]}" if code == 0 else out)
    if cmd == "gh-add":
        terminal("gh auth login -h github.com -p https -w && gh auth setup-git")
        say(True, "Log in in the terminal and browser that open")
    if cmd == "gh-remove" and len(a) == 1:
        code, out = run(["gh", "auth", "logout", "-h", "github.com", "-u", a[0]], 15)
        say(code == 0, f"Logged {a[0]} out of GitHub" if code == 0 else out)

    # ── git identity ──
    if cmd == "git-global" and len(a) == 2:
        run(["git", "config", "--global", "user.name", a[0].strip()])
        run(["git", "config", "--global", "user.email", a[1].strip()])
        say(True, "Saved")
    if cmd == "git-rule-add" and len(a) == 3:
        folder, name, email = folder_key(a[0]), a[1].strip(), a[2].strip()
        if not name or "@" not in email:
            say(False, "Give a name and an email")
        os.makedirs(GITDIR, exist_ok=True)
        f = os.path.join(GITDIR, slug(folder.strip("~/")) + ".gitconfig")
        run(["git", "config", "--file", f, "user.name", name])
        run(["git", "config", "--file", f, "user.email", email])
        key = f"includeIf.gitdir:{folder}.path"
        run(["git", "config", "--global", "--unset-all", key])
        code, out = run(["git", "config", "--global", "--add", key, f])
        say(code == 0, f"Repos in {folder} commit as {name}" if code == 0 else out)
    if cmd == "git-rule-remove" and len(a) == 1:
        folder = folder_key(a[0])
        code, out = run(["git", "config", "--global", "--get", f"includeIf.gitdir:{folder}.path"])
        run(["git", "config", "--global", "--unset-all", f"includeIf.gitdir:{folder}.path"])
        if code == 0 and out.startswith(GITDIR):
            try:
                os.remove(out)
            except OSError:
                pass
        say(True, "Removed")
    sys.exit(__doc__)


if __name__ == "__main__":
    main()
