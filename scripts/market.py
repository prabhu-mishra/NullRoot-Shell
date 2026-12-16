#!/usr/bin/env python3
"""NullRoot-Shell Marketplace: themes, wallpapers, plugins and widgets you can
add to the shell you already have, so the shell itself stays small.

  market.py fetch [index-url]   download the catalogue, print it (JSON) with
                                what's installed and what has an update
  market.py list                the same, from the last download (no network)
  market.py install <id>        install an item (or update it)
  market.py remove <id>         remove an item you installed from here
                                (to the Trash, so it can come back)

Where things go:
  themes            ~/.config/nullroot/themes/<id>       (Settings → Theme & colours)
  plugins, widgets  ~/.config/nullroot/plugins/<id>      (Settings → Plugins)
  wallpapers        ~/Pictures/Wallpapers/<file>

What's installed is kept in ~/.local/state/nullroot/market.json.

An item comes from one of:
  {"path": "items/plugins/foo"}                       a folder in the
      marketplace repo itself (the commit it came from is noted)
  {"repo": "https://github.com/a/b", "ref": "<40-hex commit>", "path": ""}
      someone else's repo, pinned to one commit, so it can't change under you
  {"url": "https://…/file.png", "sha256": "…", "file": "file.png"}
      a single file (wallpapers), checked against its sha256
"""
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.request

HOME = os.path.expanduser("~")
CFG = os.environ.get("XDG_CONFIG_HOME", os.path.join(HOME, ".config"))
STATE = os.path.join(os.environ.get("XDG_STATE_HOME", os.path.join(HOME, ".local", "state")), "nullroot")
CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.join(HOME, ".cache")), "nullroot", "market")
DEFAULT_INDEX = "https://raw.githubusercontent.com/prabhu-mishra/NullRoot-Marketplace/main/index.json"
KINDS = ("theme", "wallpaper", "plugin", "widget")
WHERE = {
    "theme": os.path.join(CFG, "nullroot", "themes"),
    "plugin": os.path.join(CFG, "nullroot", "plugins"),
    "widget": os.path.join(CFG, "nullroot", "plugins"),
    "wallpaper": os.path.join(HOME, "Pictures", "Wallpapers"),
}
ID = re.compile(r"^[a-z0-9][a-z0-9-]{0,62}$")
SHA = re.compile(r"^[0-9a-f]{40}$")


def die(msg, code=1):
    print(json.dumps({"ok": False, "error": msg}))
    sys.exit(code)


def load(path, default):
    try:
        with open(path) as f:
            return json.load(f)
    except (OSError, ValueError):
        return default


def save(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".tmp"
    with open(tmp, "w") as f:
        json.dump(data, f, indent=2)
    os.replace(tmp, path)


def installed():
    return load(os.path.join(STATE, "market.json"), {})


def set_installed(data):
    save(os.path.join(STATE, "market.json"), data)


def ver(v):
    return tuple(int(x) if x.isdigit() else 0 for x in re.split(r"[.-]", str(v or "0")))


def get(url, timeout=20):
    if not url.startswith("https://"):
        raise ValueError("only https:// downloads")
    req = urllib.request.Request(url, headers={"User-Agent": "NullRoot-Shell-Marketplace"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return r.read()


def valid(item):
    """an item the shell can show and install, or None"""
    if not isinstance(item, dict) or not ID.match(str(item.get("id", ""))) or item.get("kind") not in KINDS:
        return None
    src = item.get("source")
    if not isinstance(src, dict):
        return None
    if "url" in src:
        if item["kind"] != "wallpaper" or not str(src["url"]).startswith("https://") \
                or not re.match(r"^[0-9a-f]{64}$", str(src.get("sha256", ""))) \
                or not re.match(r"^[\w][\w .-]*\.(png|jpe?g|webp|mp4|webm)$", str(src.get("file", "")), re.I):
            return None
    elif "repo" in src:
        if not str(src["repo"]).startswith("https://") or not SHA.match(str(src.get("ref", ""))):
            return None
    elif "path" in src:
        if not re.match(r"^items/[\w./-]+$", str(src["path"])) or ".." in src["path"]:
            return None
    else:
        return None
    return item


def view(index):
    have = installed()
    raw = index.get("raw", "")
    out = []
    for it in index.get("items", []):
        it = valid(it)
        if not it:
            continue
        it = dict(it)
        p = it.get("preview", "")
        if p and not p.startswith("https://") and raw:
            it["preview"] = raw + p
        h = have.get(it["id"])
        it["installed"] = bool(h)
        it["installedVersion"] = h.get("version", "") if h else ""
        it["update"] = bool(h) and ver(it.get("version")) > ver(h.get("version"))
        out.append(it)
    return {"ok": True, "items": out, "fetched": index.get("_fetched", 0),
            "repo": index.get("repo", ""), "index": index.get("_url", "")}


def fetch(url):
    url = url or DEFAULT_INDEX
    try:
        if os.path.isfile(url):                      # a local copy (making or testing a marketplace)
            with open(url) as f:
                data = json.load(f)
        else:
            data = json.loads(get(url))
    except Exception as e:                      # offline, 404, bad JSON
        cached = load(os.path.join(CACHE, "index.json"), None)
        if cached:
            v = view(cached)
            v["stale"] = f"Couldn't reach the marketplace ({e}); showing the last list."
            return v
        die(f"Couldn't reach the marketplace: {e}")
    if not isinstance(data, dict) or data.get("format") != 1:
        die("The marketplace list is in a format this NullRoot doesn't know. Update NullRoot.")
    data["_fetched"] = int(time.time())
    data["_url"] = url
    save(os.path.join(CACHE, "index.json"), data)
    return view(data)


def git(*args, cwd=None):
    r = subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True, timeout=300)
    if r.returncode != 0:
        raise RuntimeError((r.stderr or r.stdout).strip().splitlines()[-1] if (r.stderr or r.stdout).strip() else "git failed")
    return r.stdout.strip()


def fetch_folder(repo, ref, path, dest_parent):
    """get one folder of a repo at a commit (or the default branch) into a temp dir; return (dir, commit)"""
    tmp = tempfile.mkdtemp(prefix="nr-market-", dir=dest_parent)
    work = os.path.join(tmp, "repo")
    os.makedirs(work)
    git("init", "-q", cwd=work)
    git("remote", "add", "origin", repo, cwd=work)
    if path:
        git("sparse-checkout", "set", "--no-cone", "/" + path.strip("/") + "/", cwd=work)
    git("fetch", "-q", "--depth", "1", "--filter=blob:none", "origin", ref or "HEAD", cwd=work)
    git("checkout", "-q", "FETCH_HEAD", cwd=work)
    commit = git("rev-parse", "HEAD", cwd=work)
    src = os.path.join(work, path) if path else work
    if not os.path.isdir(src):
        shutil.rmtree(tmp, ignore_errors=True)
        raise RuntimeError(f"{path} isn't in that repo")
    shutil.rmtree(os.path.join(src, ".git"), ignore_errors=True)
    return tmp, src, commit


def trash(path):
    if not os.path.exists(path):
        return
    if shutil.which("gio") and subprocess.run(["gio", "trash", path], capture_output=True).returncode == 0:
        return
    shutil.rmtree(path) if os.path.isdir(path) else os.remove(path)


def find(item_id):
    idx = load(os.path.join(CACHE, "index.json"), None)
    if not idx:
        die("Open the marketplace once first (it downloads the list).")
    for it in idx.get("items", []):
        if it.get("id") == item_id and valid(it):
            return idx, it
    die(f"No item called {item_id} in the marketplace.")


def install(item_id):
    idx, it = find(item_id)
    kind, src = it["kind"], it["source"]
    base = WHERE[kind]
    os.makedirs(base, exist_ok=True)
    have = installed()
    rec = {"kind": kind, "version": str(it.get("version", "")), "name": it.get("name", item_id),
           "at": int(time.time())}

    if "url" in src:                                     # one file: a wallpaper
        data = get(src["url"], timeout=300)
        if hashlib.sha256(data).hexdigest() != src["sha256"]:
            die("The download doesn't match its checksum, so it wasn't saved.")
        dest = os.path.join(base, os.path.basename(src["file"]))
        if os.path.exists(dest) and item_id not in have:
            die(f"{os.path.basename(dest)} is already in your wallpapers.")
        with open(dest + ".part", "wb") as f:
            f.write(data)
        os.replace(dest + ".part", dest)
        rec["path"] = dest
    else:                                                # a folder: theme, plugin, widget
        repo = src.get("repo") or idx.get("repo")
        if not repo:
            die("This item doesn't say where it comes from.")
        dest = os.path.join(base, item_id)
        if os.path.exists(dest) and item_id not in have:
            die(f"You already have a {kind} called {item_id} that didn't come from the marketplace.")
        try:
            os.makedirs(CACHE, exist_ok=True)
            tmp, folder, commit = fetch_folder(repo, src.get("ref", ""), src.get("path", ""), CACHE)
        except Exception as e:
            die(f"Download failed: {e}")
        try:
            if kind in ("plugin", "widget"):
                man = load(os.path.join(folder, "plugin.json"), None)
                if not isinstance(man, dict):
                    die("This plugin has no plugin.json.")
                man["id"] = item_id                      # the folder name is the id
                save(os.path.join(folder, "plugin.json"), man)
            if os.path.exists(dest):
                trash(dest)                              # the old version, for an update
            shutil.move(folder, dest)
        finally:
            shutil.rmtree(tmp, ignore_errors=True)
        rec["path"] = dest
        rec["commit"] = commit
    have[item_id] = rec
    set_installed(have)
    print(json.dumps({"ok": True, "id": item_id, "kind": kind, "path": rec["path"]}))


def remove(item_id):
    have = installed()
    rec = have.get(item_id)
    if not rec:
        die(f"{item_id} wasn't installed from the marketplace.")
    p = rec.get("path", "")
    # only ever inside the folders the marketplace writes to
    if p and any(os.path.realpath(p).startswith(os.path.realpath(d) + os.sep) for d in set(WHERE.values())):
        trash(p)
    del have[item_id]
    set_installed(have)
    print(json.dumps({"ok": True, "id": item_id, "kind": rec.get("kind")}))


def main():
    a = sys.argv[1:]
    if not a or a[0] in ("-h", "--help"):
        print(__doc__)
        return
    cmd = a[0]
    if cmd == "fetch":
        print(json.dumps(fetch(a[1] if len(a) > 1 else "")))
    elif cmd == "list":
        idx = load(os.path.join(CACHE, "index.json"), None)
        print(json.dumps(view(idx) if idx else {"ok": True, "items": []}))
    elif cmd in ("install", "remove") and len(a) == 2:
        if not ID.match(a[1]):
            die("bad id")
        try:
            install(a[1]) if cmd == "install" else remove(a[1])
        except SystemExit:
            raise
        except Exception as e:                  # network, disk: say it plainly
            die(f"Couldn't {cmd} it: {e}")
    else:
        die("usage: market.py fetch [url] | list | install <id> | remove <id>")


if __name__ == "__main__":
    main()
