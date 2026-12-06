#!/usr/bin/env python3
"""NullRoot-Shell default apps.

  defaults.py state                      JSON: categories, installed apps, current choice
  defaults.py set <category> <app>       app = desktop id (firefox.desktop) or, for
                                         the AI agent, a command (claude)
  defaults.py open <role> [args...]      start the default: terminal browser files
                                         editor ai video music images pdf mail
                                         (terminal -e cmd… runs cmd in it)

File types go to ~/.config/mimeapps.list (what xdg-open, browsers and file
managers read). Terminal and AI agent go to ~/.config/nullroot/defaults.json.
"""
import configparser, glob, json, os, shlex, shutil, subprocess, sys

HOME = os.path.expanduser("~")
CFG = os.environ.get("XDG_CONFIG_HOME", os.path.join(HOME, ".config"))
DATA_HOME = os.environ.get("XDG_DATA_HOME", os.path.join(HOME, ".local", "share"))
DATA_DIRS = [DATA_HOME] + os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":")
MIMEAPPS = os.path.join(CFG, "mimeapps.list")
ROLES = os.path.join(CFG, "nullroot", "defaults.json")
# apps started from Hyprland often lack the user's own bin folders, where
# AI agents (npm, bun, cargo, pipx…) usually live; add them for us and our children
_extra = [os.path.join(HOME, p) for p in (".local/bin", ".npm-global/bin", ".bun/bin", ".cargo/bin",
                                          "go/bin", ".deno/bin", ".opencode/bin", ".claude/local")]
os.environ["PATH"] = os.pathsep.join([p for p in _extra if os.path.isdir(p)] + [os.environ.get("PATH", "")])

V = lambda *t: ["video/" + x for x in t]
A = lambda *t: ["audio/" + x for x in t]
I = lambda *t: ["image/" + x for x in t]
CATEGORIES = [
    {"id": "browser", "name": "Web browser", "icon": "public", "role": "browser",
     "mimes": ["x-scheme-handler/http", "x-scheme-handler/https", "text/html", "application/xhtml+xml",
               "x-scheme-handler/about", "x-scheme-handler/unknown"],
     "cats": ["WebBrowser"], "suggest": ["firefox", "chromium", "brave-origin-bin", "google-chrome"]},
    {"id": "terminal", "name": "Terminal", "icon": "terminal", "role": "terminal", "mimes": [],
     "cats": ["TerminalEmulator"], "suggest": ["kitty", "alacritty", "foot", "ghostty", "wezterm"]},
    {"id": "editor", "name": "Code editor", "icon": "code", "role": "editor",
     "mimes": ["text/plain", "text/x-python", "text/x-csrc", "text/x-chdr", "text/x-c++src", "text/x-c++hdr",
               "text/x-java", "text/javascript", "application/javascript", "application/json", "text/x-rust",
               "text/x-go", "text/markdown", "text/x-lua", "application/x-yaml", "application/toml",
               "text/x-shellscript", "application/x-shellscript", "text/x-cmake", "text/x-makefile",
               "text/css", "application/xml", "text/x-qml"],
     "cats": ["TextEditor", "IDE"], "suggest": ["visual-studio-code-bin", "vscodium-bin", "zed", "neovim", "kate", "gnome-text-editor"]},
    {"id": "ai", "name": "AI agent", "icon": "auto_awesome", "role": "ai", "mimes": [], "cats": [],
     "suggest": []},
    {"id": "files", "name": "File manager", "icon": "folder", "role": "files",
     "mimes": ["inode/directory"], "cats": ["FileManager"], "suggest": ["nautilus", "thunar", "nemo", "dolphin"]},
    {"id": "video", "name": "Video player", "icon": "movie", "role": "video",
     "mimes": V("mp4", "x-matroska", "webm", "quicktime", "x-msvideo", "mpeg", "ogg", "x-flv", "3gpp",
                "x-ms-wmv", "mp2t", "x-m4v"),
     "prefix": "video/", "suggest": ["mpv", "celluloid", "haruna", "vlc"]},
    {"id": "music", "name": "Music player", "icon": "music_note", "role": "music",
     "mimes": A("mpeg", "flac", "ogg", "x-wav", "wav", "mp4", "x-m4a", "aac", "opus", "x-vorbis+ogg",
                "x-opus+ogg", "webm", "x-ms-wma"),
     "prefix": "audio/", "suggest": ["amberol", "elisa", "rhythmbox", "vlc"]},
    {"id": "images", "name": "Image viewer", "icon": "image", "role": "images",
     "mimes": I("png", "jpeg", "gif", "webp", "bmp", "svg+xml", "tiff", "avif", "heic", "x-icon", "jxl"),
     "prefix": "image/", "suggest": ["loupe", "gwenview", "imv", "eog"]},
    {"id": "pdf", "name": "PDF & documents", "icon": "picture_as_pdf", "role": "pdf",
     "mimes": ["application/pdf", "application/epub+zip", "image/vnd.djvu"],
     "suggest": ["papers", "okular", "zathura-pdf-mupdf"]},
    {"id": "archives", "name": "Archives", "icon": "folder_zip", "role": None,
     "mimes": ["application/zip", "application/x-tar", "application/x-compressed-tar", "application/gzip",
               "application/x-7z-compressed", "application/vnd.rar", "application/x-rar", "application/zstd",
               "application/x-zstd-compressed-tar", "application/x-xz-compressed-tar"],
     "suggest": ["ark", "file-roller"]},
    {"id": "mail", "name": "Email", "icon": "mail", "role": "mail",
     "mimes": ["x-scheme-handler/mailto"], "cats": ["Email"], "suggest": ["thunderbird"]},
]
CAT = {c["id"]: c for c in CATEGORIES}
# AI agents that run in the terminal: command -> name
AGENTS = {"claude": "Claude Code", "codex": "Codex", "gemini": "Gemini CLI", "opencode": "opencode",
          "crush": "Crush", "aider": "Aider", "goose": "Goose", "qwen": "Qwen Code",
          "cursor-agent": "Cursor Agent", "amp": "Amp", "copilot": "Copilot CLI"}
# how each terminal runs a command
TERM_EXEC = {"foot": [], "wezterm": ["start", "--"], "gnome-terminal": ["--"], "kgx": ["--"],
             "ptyxis": ["--"], "konsole": ["-e"], "xterm": ["-e"]}


# ── desktop entries ──
def desktop_files():
    seen = {}
    for d in DATA_DIRS:
        base = os.path.join(d, "applications")
        for path in glob.glob(os.path.join(base, "**", "*.desktop"), recursive=True):
            did = os.path.relpath(path, base).replace("/", "-")
            seen.setdefault(did, path)          # earlier dirs (user) win
    return seen


def read_entry(path):
    cp = configparser.RawConfigParser(strict=False, interpolation=None)
    cp.optionxform = str
    try:
        cp.read(path, encoding="utf-8")
        e = cp["Desktop Entry"]
    except Exception:
        return None
    if e.get("Type", "Application") != "Application":
        return None
    return {
        "name": e.get("Name", ""), "icon": e.get("Icon", ""), "exec": e.get("Exec", ""),
        "terminal": e.get("Terminal", "false").lower() == "true",
        "hidden": e.get("NoDisplay", "false").lower() == "true" or e.get("Hidden", "false").lower() == "true",
        "mimes": [m for m in e.get("MimeType", "").split(";") if m],
        "cats": [c for c in e.get("Categories", "").split(";") if c],
    }


def apps():
    out = {}
    for did, path in desktop_files().items():
        e = read_entry(path)
        if e and e["name"]:
            e["id"], e["path"] = did, path
            out[did] = e
    return out


# categories where an app must also *be* that kind of app, not just open the files
NEED_CATS = {"terminal": ["TerminalEmulator"], "files": ["FileManager"],
             "editor": ["TextEditor", "IDE", "Development"], "browser": ["WebBrowser"]}
# browsers open nearly everything; only offer them where it makes sense
BROWSER_OK = {"browser", "pdf", "mail"}


def candidates(cat, all_apps):
    res = []
    for a in all_apps.values():
        if a["hidden"]:
            continue
        cid = cat["id"]
        if cid in NEED_CATS:
            ok = any(c in a["cats"] for c in NEED_CATS[cid])
            if cid == "editor":
                ok = ok and "TerminalEmulator" not in a["cats"] and "WebBrowser" not in a["cats"] \
                    and (any(m.startswith("text/") for m in a["mimes"]) or "TextEditor" in a["cats"] or "IDE" in a["cats"])
        else:
            ok = any(m in a["mimes"] for m in cat["mimes"]) or any(c in a["cats"] for c in cat.get("cats", []))
            if cat.get("prefix"):
                ok = ok or any(m.startswith(cat["prefix"]) for m in a["mimes"])
            if "WebBrowser" in a["cats"] and cid not in BROWSER_OK:
                ok = False
        if ok:
            res.append({"id": a["id"], "name": a["name"], "icon": a["icon"], "terminal": a["terminal"]})
    return sorted(res, key=lambda x: x["name"].lower())


# ── mimeapps.list ──
def mimeapps_files():
    desk = [d.lower() for d in os.environ.get("XDG_CURRENT_DESKTOP", "").split(":") if d]
    f = [os.path.join(CFG, d + "-mimeapps.list") for d in desk] + [MIMEAPPS]
    for d in os.environ.get("XDG_CONFIG_DIRS", "/etc/xdg").split(":"):
        f += [os.path.join(d, x + "-mimeapps.list") for x in desk] + [os.path.join(d, "mimeapps.list")]
    for d in DATA_DIRS:
        f += [os.path.join(d, "applications", x + "-mimeapps.list") for x in desk]
        f += [os.path.join(d, "applications", "mimeapps.list")]
    return f


def read_sections(path):
    secs, cur = {}, None
    try:
        for line in open(path, encoding="utf-8"):
            line = line.rstrip("\n")
            if line.startswith("[") and line.endswith("]"):
                cur = line[1:-1]
                secs.setdefault(cur, [])
            elif cur is not None and "=" in line and not line.lstrip().startswith("#"):
                k, v = line.split("=", 1)
                secs[cur].append((k.strip(), v.strip()))
    except OSError:
        pass
    return secs


def current_default(mime, all_apps):
    for f in mimeapps_files():
        for k, v in read_sections(f).get("Default Applications", []):
            if k == mime:
                for did in v.split(";"):
                    if did in all_apps:
                        return did
    # nothing chosen: what the system would pick (first app that handles it)
    for d in DATA_DIRS:
        for k, v in read_sections(os.path.join(d, "applications", "mimeinfo.cache")).get("MIME Cache", []):
            if k == mime:
                for did in v.split(";"):
                    if did in all_apps and not all_apps[did]["hidden"]:
                        return did
    return ""


def write_defaults(mimes, did):
    secs = read_sections(MIMEAPPS)
    order = list(secs.keys())
    for sec in ("Default Applications", "Added Associations"):
        if sec not in secs:
            secs[sec] = []
            order.append(sec)
    d = dict(secs["Default Applications"])
    for m in mimes:
        d[m] = did + ";"
    secs["Default Applications"] = list(d.items())
    added = dict(secs["Added Associations"])
    for m in mimes:
        rest = [x for x in added.get(m, "").split(";") if x and x != did]
        added[m] = ";".join([did] + rest) + ";"
    secs["Added Associations"] = list(added.items())
    os.makedirs(CFG, exist_ok=True)
    if os.path.exists(MIMEAPPS) and not os.path.exists(MIMEAPPS + ".bak-nullroot"):
        shutil.copy(MIMEAPPS, MIMEAPPS + ".bak-nullroot")       # first change: keep the original
    tmp = MIMEAPPS + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        for sec in order:
            f.write(f"[{sec}]\n")
            for k, v in secs[sec]:
                f.write(f"{k}={v}\n")
            f.write("\n")
    os.replace(tmp, MIMEAPPS)


# ── roles (terminal, AI agent) ──
# Suggestions that come from the AUR: package -> (label, its .desktop file).
# Installed with your AUR helper (Settings → System → AUR helper).
AUR = {
    "brave-origin-bin": ("Brave Origin", "brave-origin.desktop"),
    "google-chrome": ("Google Chrome", "google-chrome.desktop"),
    "visual-studio-code-bin": ("VS Code", "code.desktop"),
    "vscodium-bin": ("VSCodium", "codium.desktop"),
}


def suggestions(c, found, all_apps):
    """What the category offers to install, minus what's already here."""
    out = []
    for pkg in c["suggest"]:
        if pkg in AUR:
            name, desktop = AUR[pkg]
            if desktop not in all_apps:
                out.append({"pkg": pkg, "name": name, "aur": True})
            continue
        key = pkg.split("-")[0]
        if not any(key in a["id"].lower() or key in a["name"].lower() for a in found):
            out.append({"pkg": pkg, "name": pkg.replace("-pdf-mupdf", ""), "aur": False})
    return out


def roles():
    try:
        return json.load(open(ROLES))
    except Exception:
        return {}


def save_roles(r):
    os.makedirs(os.path.dirname(ROLES), exist_ok=True)
    json.dump(r, open(ROLES, "w"), indent=2)


def terminal_id(all_apps):
    t = roles().get("terminal", "")
    if t in all_apps:
        return t
    for c in candidates(CAT["terminal"], all_apps):
        return c["id"]
    return ""


def state():
    all_apps = apps()
    r = roles()
    out = []
    for c in CATEGORIES:
        item = {k: c[k] for k in ("id", "name", "icon", "suggest")}
        item["role"] = c["role"]
        if c["id"] == "ai":
            found = [{"id": cmd, "name": n, "icon": "", "terminal": True} for cmd, n in AGENTS.items() if shutil.which(cmd)]
            cur = r.get("ai", "")
            if cur and not any(f["id"] == cur for f in found):
                found.append({"id": cur, "name": cur, "icon": "", "terminal": True, "custom": True})
            item["apps"], item["current"] = found, cur or (found[0]["id"] if found else "")
        elif c["id"] == "terminal":
            item["apps"], item["current"] = candidates(c, all_apps), terminal_id(all_apps)
        else:
            item["apps"] = candidates(c, all_apps)
            item["current"] = current_default(c["mimes"][0], all_apps)
            if item["current"] and not any(a["id"] == item["current"] for a in item["apps"]):
                a = all_apps[item["current"]]
                item["apps"].append({"id": a["id"], "name": a["name"], "icon": a["icon"], "terminal": a["terminal"]})
        item["suggest"] = suggestions(c, item["apps"], all_apps)
        names = {a["id"]: a["name"] for a in item["apps"]}
        item["currentName"] = names.get(item["current"], item["current"])
        out.append(item)
    return {"categories": out}


def cmd_set(cat_id, value):
    c = CAT.get(cat_id) or sys.exit(f"unknown category {cat_id}")
    if cat_id in ("ai", "terminal"):
        r = roles()
        r[cat_id] = value
        save_roles(r)
        if cat_id == "terminal":     # xdg-terminal-exec reads this
            with open(os.path.join(CFG, "xdg-terminals.list"), "w") as f:
                f.write(value + "\n")
        return
    if value not in apps():
        sys.exit(f"no app {value}")
    write_defaults(c["mimes"], value)
    if cat_id == "browser" and shutil.which("xdg-settings"):
        subprocess.run(["xdg-settings", "set", "default-web-browser", value], capture_output=True)


# ── open ──
def exec_argv(entry, files=()):
    argv = []
    for tok in shlex.split(entry["exec"]):
        if tok in ("%f", "%u"):
            argv += list(files[:1])
        elif tok in ("%F", "%U"):
            argv += list(files)
        elif tok == "%i":
            if entry["icon"]:
                argv += ["--icon", entry["icon"]]
        elif tok == "%c":
            argv.append(entry["name"])
        elif tok in ("%k", "%d", "%D", "%n", "%N", "%v", "%m"):
            pass
        else:
            argv.append(tok.replace("%%", "%"))
    return argv


def terminal_argv(all_apps, cmd=None):
    tid = terminal_id(all_apps)
    base = exec_argv(all_apps[tid]) if tid else ["kitty"]
    if not cmd:
        return base
    flag = TERM_EXEC.get(os.path.basename(base[0]), ["-e"])
    return base + flag + cmd


def spawn(argv):
    subprocess.Popen(argv, start_new_session=True, stdin=subprocess.DEVNULL,
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def cmd_open(role, args):
    all_apps = apps()
    if role == "terminal":
        if args and args[0] == "-e":
            args = args[1:]
        return spawn(terminal_argv(all_apps, args or None))
    if role == "ai":
        cur = roles().get("ai") or next((c for c in AGENTS if shutil.which(c)), "")
        if not cur:
            sys.exit("no AI agent chosen (NullRoot Settings → Default apps)")
        cwd = args[0] if args and os.path.isdir(args[0]) else HOME
        os.chdir(cwd)
        return spawn(terminal_argv(all_apps, shlex.split(cur)))
    c = next((c for c in CATEGORIES if c["role"] == role), None) or sys.exit(f"unknown role {role}")
    did = current_default(c["mimes"][0], all_apps)
    if not did:
        sys.exit(f"no default {c['name'].lower()} set")
    e = all_apps[did]
    argv = exec_argv(e, args)
    spawn(terminal_argv(all_apps, argv) if e["terminal"] else argv)


if __name__ == "__main__":
    a = sys.argv[1:]
    if not a:
        print(__doc__); sys.exit(0)
    if a[0] == "state":
        print(json.dumps(state()))
    elif a[0] == "set" and len(a) == 3:
        cmd_set(a[1], a[2])
    elif a[0] == "open" and len(a) >= 2:
        cmd_open(a[1], a[2:])
    elif a[0] == "agents":
        cur = roles().get("ai") or next((c for c in AGENTS if shutil.which(c)), "")
        print(json.dumps([{"id": k, "name": v, "installed": bool(shutil.which(k)), "default": k == cur}
                          for k, v in AGENTS.items()]))
    elif a[0] == "agent-cmd":
        print(roles().get("ai") or next((c for c in AGENTS if shutil.which(c)), ""))
    else:
        print(__doc__); sys.exit(1)
