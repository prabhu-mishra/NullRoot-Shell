#!/usr/bin/env python3
"""NullRoot-Shell plugin tool.

  plugin.py list                         installed plugins (JSON with --json)
  plugin.py new <name> [parts...]        make a plugin from the template
                                         parts: bar desktop cc launcher daemon settings
  plugin.py install <git-url|folder>     clone a plugin (or copy a local folder)
  plugin.py update <id>                  git pull a plugin that came from git
  plugin.py remove <id>                  move a plugin to the trash

Plugins live in ~/.config/nullroot/plugins/<id>/ with a plugin.json.
"""
import json, os, re, shutil, subprocess, sys, time

HOME = os.path.expanduser("~")
DIR = os.path.join(os.environ.get("XDG_CONFIG_HOME", os.path.join(HOME, ".config")), "nullroot", "plugins")
TEMPLATE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "plugins", "template")
PARTS = {  # part -> (plugin.json key, template file)
    "bar": ("bar", "Bar.qml"), "desktop": ("desktop", "Desktop.qml"),
    "cc": ("controlCenter", "Tile.qml"), "launcher": ("launcher", "Launcher.qml"),
    "daemon": ("daemon", "Daemon.qml"), "settings": ("settings", "Settings.qml"),
}


def die(msg):
    print("error: " + msg, file=sys.stderr)
    sys.exit(1)


def slug(name):
    s = re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")
    return s or "plugin"


def read_manifest(path):
    try:
        with open(os.path.join(path, "plugin.json")) as f:
            m = json.load(f)
        if not isinstance(m, dict):
            raise ValueError("plugin.json is not an object")
    except Exception as e:  # broken plugin: still list it so the user can fix/remove it
        return {"id": os.path.basename(path), "name": os.path.basename(path), "error": str(e)}
    m.setdefault("id", os.path.basename(path))
    m["id"] = os.path.basename(path)          # the folder name is the id
    m.setdefault("name", m["id"])
    m["git"] = os.path.isdir(os.path.join(path, ".git"))
    req = m.get("requires", [])
    m["missing"] = [r for r in req if isinstance(r, str) and not shutil.which(r)]
    return m


def cmd_list(args):
    os.makedirs(DIR, exist_ok=True)
    out = [read_manifest(os.path.join(DIR, d)) for d in sorted(os.listdir(DIR))
           if os.path.isdir(os.path.join(DIR, d)) and not d.startswith(".")]
    if "--json" in args:
        print(json.dumps({"dir": DIR, "plugins": out}))
        return
    if not out:
        print(f"No plugins yet. Make one:  {sys.argv[0]} new \"My plugin\" bar")
    for m in out:
        parts = [p for p, (k, _) in PARTS.items() if m.get(k)]
        print(f"{m['id']:<20} {m.get('version', ''):<8} {', '.join(parts) or m.get('error', '')}")


def cmd_new(args):
    if not args:
        die("give it a name:  plugin.py new \"My plugin\" bar desktop")
    name, parts = args[0], [p.lower() for p in args[1:]] or ["bar"]
    bad = [p for p in parts if p not in PARTS]
    if bad:
        die("unknown part(s): " + ", ".join(bad) + ". Use: " + " ".join(PARTS))
    pid = slug(name)
    dest = os.path.join(DIR, pid)
    if os.path.exists(dest):
        die(f"'{pid}' already exists")
    os.makedirs(dest)
    manifest = {"name": name, "description": "What " + name + " does.", "author": "",
                "version": "0.1.0", "icon": "extension", "requires": []}
    for p in parts:
        key, fname = PARTS[p]
        shutil.copy(os.path.join(TEMPLATE, fname), os.path.join(dest, fname))
        manifest[key] = {"file": fname, "trigger": "!"} if p == "launcher" else fname
    with open(os.path.join(dest, "plugin.json"), "w") as f:
        json.dump(manifest, f, indent=4)
        f.write("\n")
    shutil.copy(os.path.join(TEMPLATE, "README.md"), os.path.join(dest, "README.md"))
    print(dest)


def cmd_install(args):
    if not args:
        die("give a git URL or a folder")
    src = args[0]
    os.makedirs(DIR, exist_ok=True)
    if os.path.isdir(src):
        dest = os.path.join(DIR, slug(os.path.basename(os.path.abspath(src))))
        if os.path.exists(dest):
            die(f"'{os.path.basename(dest)}' already exists")
        shutil.copytree(src, dest)
    else:
        if not re.match(r"^(https://|git@|ssh://)", src):
            die("that doesn't look like a git URL (https://… or git@…)")
        name = slug(re.sub(r"\.git$", "", src.rstrip("/").split("/")[-1].split(":")[-1]))
        dest = os.path.join(DIR, name)
        if os.path.exists(dest):
            die(f"'{name}' already exists")
        r = subprocess.run(["git", "clone", "--depth", "1", "--", src, dest])
        if r.returncode:
            shutil.rmtree(dest, ignore_errors=True)
            die("git clone failed")
    if not os.path.exists(os.path.join(dest, "plugin.json")):
        shutil.rmtree(dest, ignore_errors=True)
        die("no plugin.json in it, so it isn't a NullRoot plugin")
    print(dest)


def plugin_path(args):
    if not args:
        die("which plugin?")
    p = os.path.join(DIR, os.path.basename(args[0]))
    if not os.path.isdir(p):
        die(f"no plugin '{args[0]}'")
    return p


def cmd_update(args):
    p = plugin_path(args)
    if not os.path.isdir(os.path.join(p, ".git")):
        die("this plugin wasn't installed from git")
    sys.exit(subprocess.run(["git", "-C", p, "pull", "--ff-only"]).returncode)


def cmd_remove(args):
    p = plugin_path(args)
    if shutil.which("gio") and subprocess.run(["gio", "trash", p], capture_output=True).returncode == 0:
        print("moved to trash")
        return
    trash = os.path.join(DIR, ".removed")
    os.makedirs(trash, exist_ok=True)
    shutil.move(p, os.path.join(trash, os.path.basename(p) + "-" + time.strftime("%Y%m%d-%H%M%S")))
    print("moved to " + trash)


if __name__ == "__main__":
    cmds = {"list": cmd_list, "new": cmd_new, "install": cmd_install, "update": cmd_update, "remove": cmd_remove}
    if len(sys.argv) < 2 or sys.argv[1] not in cmds:
        print(__doc__)
        sys.exit(0 if len(sys.argv) < 2 else 1)
    cmds[sys.argv[1]](sys.argv[2:])
