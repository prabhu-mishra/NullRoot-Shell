#!/usr/bin/env python3
"""NullRoot-Shell web apps: a website as its own app (own window, launcher icon).

  webapps.py list                  JSON list of your web apps
  webapps.py add <name> <url> [icon-url-or-path]
  webapps.py remove <id>
  webapps.py browser               which browser opens them

Each one is ~/.local/share/applications/nullroot-webapp-<id>.desktop, opened
in a Chromium-based browser's --app window (Brave, Chromium, Chrome, Vivaldi,
Edge…), or a Firefox window if that's all there is. The icon is the site's
own (apple-touch-icon / icon link / favicon), fetched from the site itself.
"""
import html.parser
import json
import os
import re
import shutil
import subprocess
import sys
import urllib.parse
import urllib.request

HOME = os.path.expanduser("~")
APPS = os.path.join(HOME, ".local", "share", "applications")
ICONS = os.path.join(HOME, ".local", "share", "nullroot", "webapp-icons")
PREFIX = "nullroot-webapp-"
CHROMIUMS = ["brave-origin", "brave", "brave-browser", "chromium", "google-chrome-stable", "google-chrome",
             "vivaldi-stable", "vivaldi", "microsoft-edge-stable", "helium-browser", "thorium-browser"]
UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130 Safari/537.36"


def browser():
    for b in CHROMIUMS:
        if shutil.which(b):
            return b, True
    for b in ("firefox", "zen-browser", "librewolf"):
        if shutil.which(b):
            return b, False
    return "xdg-open", False


def slug(name):
    return re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-") or "app"


def fetch(url, limit=2_000_000):
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=8) as r:
        return r.read(limit), r.headers.get_content_type(), r.geturl()


class Links(html.parser.HTMLParser):
    def __init__(self):
        super().__init__()
        self.icons = []

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if tag == "link" and a.get("href"):
            rel = (a.get("rel") or "").lower()
            if "icon" in rel:
                size = 0
                m = re.match(r"(\d+)x", a.get("sizes") or "")
                if m:
                    size = int(m.group(1))
                elif "apple-touch" in rel:
                    size = 180
                elif (a.get("href") or "").endswith(".svg"):
                    size = 150
                self.icons.append((size, a["href"]))
        elif tag == "meta" and (a.get("property") == "og:image") and a.get("content"):
            self.icons.append((1, a["content"]))


def get_icon(url, ident, given=""):
    os.makedirs(ICONS, exist_ok=True)
    if given and os.path.exists(os.path.expanduser(given)):
        return os.path.expanduser(given)
    candidates = [given] if given else []
    try:
        body, _, final = fetch(url)
        p = Links()
        p.feed(body.decode("utf-8", "replace"))
        candidates += [urllib.parse.urljoin(final, h) for _, h in sorted(p.icons, key=lambda x: -x[0])
                       if not h.startswith("data:")]
        base = final
    except Exception:
        base = url
    candidates.append(urllib.parse.urljoin(base, "/favicon.ico"))
    for c in candidates:
        try:
            data, ctype, _ = fetch(c)
        except Exception:
            continue
        if len(data) < 64:
            continue
        ext = ".svg" if "svg" in ctype or c.split("?")[0].endswith(".svg") else \
              ".ico" if "icon" in ctype or c.split("?")[0].endswith(".ico") else \
              ".jpg" if "jpeg" in ctype else ".webp" if "webp" in ctype else ".png"
        path = os.path.join(ICONS, ident + ext)
        with open(path, "wb") as f:
            f.write(data)
        return path
    return "applications-internet"


def desktop_path(ident):
    return os.path.join(APPS, PREFIX + ident + ".desktop")


def add(name, url, icon=""):
    if not re.match(r"^https?://", url):
        url = "https://" + url
    p = urllib.parse.urlparse(url)
    if not p.netloc:
        sys.exit("not a web address")
    ident = slug(name)
    b, app_mode = browser()
    icon_path = get_icon(url, ident, icon)
    q = url.replace('"', "%22")
    exe = f'{b} --app="{q}"' if app_mode else f'{b} --new-window "{q}"'
    os.makedirs(APPS, exist_ok=True)
    with open(desktop_path(ident), "w") as f:
        f.write("[Desktop Entry]\n"
                "Type=Application\n"
                f"Name={name}\n"
                f"Comment={p.netloc} web app\n"
                f"Exec={exe}\n"
                f"Icon={icon_path}\n"
                "Terminal=false\n"
                "Categories=Network;WebApp;\n"
                f"X-NullRoot-WebApp={url}\n")
    subprocess.run(["update-desktop-database", APPS], capture_output=True)
    return {"id": ident, "name": name, "url": url, "icon": icon_path}


def lst():
    out = []
    if not os.path.isdir(APPS):
        return out
    for fn in sorted(os.listdir(APPS)):
        if not (fn.startswith(PREFIX) and fn.endswith(".desktop")):
            continue
        d = {}
        for line in open(os.path.join(APPS, fn), errors="replace"):
            k, _, v = line.strip().partition("=")
            d.setdefault(k, v)
        out.append({"id": fn[len(PREFIX):-8], "name": d.get("Name", ""), "url": d.get("X-NullRoot-WebApp", ""),
                    "icon": d.get("Icon", "")})
    return out


def remove(ident):
    if not re.match(r"^[a-z0-9-]+$", ident):
        sys.exit("bad id")
    p = desktop_path(ident)
    if os.path.exists(p):
        icon = next((a["icon"] for a in lst() if a["id"] == ident), "")
        os.remove(p)
        if icon.startswith(ICONS) and os.path.exists(icon):
            os.remove(icon)
    subprocess.run(["update-desktop-database", APPS], capture_output=True)


def main():
    a = sys.argv[1:]
    if not a:
        sys.exit(__doc__)
    if a[0] == "list":
        print(json.dumps(lst()))
    elif a[0] == "add" and len(a) >= 3:
        print(json.dumps(add(a[1].strip(), a[2].strip(), a[3] if len(a) > 3 else "")))
    elif a[0] == "remove" and len(a) == 2:
        remove(a[1])
        print("removed")
    elif a[0] == "browser":
        b, app_mode = browser()
        print(json.dumps({"browser": b, "appMode": app_mode}))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
