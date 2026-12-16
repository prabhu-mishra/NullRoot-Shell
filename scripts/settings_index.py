#!/usr/bin/env python3
"""Everything Settings' search can find, read straight from the pages.

Prints a JSON list: {page, plugin, type, title, group, icon, sub, words, key, option}.
A new row in a page is searchable without writing it down anywhere else.

A row whose title changes while it runs (title: busy ? "…" : "…") needs a name:
    find: "Mode | lite developer normal"      (name | more words, optional)
A comment does it for things that aren't rows:
    // find: Themes | preset look

    settings_index.py            the index
    settings_index.py --check    rows that still have no name (for developers)
"""
import glob, json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAGES = os.path.join(ROOT, "modules/settings/pages")
PLUGINS = os.path.expanduser("~/.config/nullroot/plugins")
ROW = re.compile(r"(Row|Switch|Slider|Picker)$")
NOT_ROWS = {"Row", "M3Switch", "ValueSlider"}
PROP = re.compile(r"(title|sub|icon|key|option|find|label)\s*:\s*")
OBJ = re.compile(r"([A-Z]\w*(?:\.[A-Z]\w*)?)\s*\{")


def string(s, i):
    """The string that starts at s[i], and where it ends."""
    q, out, i = s[i], [], i + 1
    while i < len(s) and s[i] != q:
        if s[i] == "\\":
            i += 1
            out.append({"n": " ", "t": " "}.get(s[i], s[i]))
        else:
            out.append(s[i])
        i += 1
    return "".join(out), i + 1


def parse(src):
    """(entries, rows without a name)"""
    entries, unnamed, stack = [], [], []
    i, start = 0, True                  # start: a property may begin here
    while i < len(src):
        c = src[i]
        if src.startswith("//", i):
            end = src.find("\n", i)
            end = len(src) if end < 0 else end
            m = re.match(r"//\s*find:\s*(.+)", src[i:end])
            if m:
                name, _, words = m[1].partition("|")
                entries.append({"type": "Text", "title": name.strip(), "words": words.strip(), "group": ""})
            i = end
            continue
        if src.startswith("/*", i):
            i = src.find("*/", i) + 2
            continue
        if c in "\"'`":
            _, i = string(src, i)
            start = False
            continue
        if c.isspace():
            start = start or c == "\n"
            i += 1
            continue
        if c.isalpha() or c == "_":
            m = OBJ.match(src, i)
            if m:
                stack.append({"type": m[1], "line": src.count("\n", 0, i) + 1, "labels": []})
                i, start = m.end(), True
                continue
            m = PROP.match(src, i) if stack else None
            if m and (start or m[1] == "label"):
                i = m.end()
                if i < len(src) and src[i] == '"':
                    val, end = string(src, i)
                    nxt = re.match(r"\s*(.)", src[end:], re.S)
                    if m[1] == "label":
                        for o in reversed(stack):
                            if ROW.search(o["type"]) and o["type"] not in NOT_ROWS:
                                o["labels"].append(val)
                                break
                    elif not (nxt and nxt[1] in "+?:&|=."):
                        stack[-1][m[1]] = val
                    i = end
                elif m[1] != "label":
                    if "modelData" not in src[i:].split("\n", 1)[0]:      # a list of your own things
                        stack[-1].setdefault("dynamic", set()).add(m[1])
                start = False
                continue
            i = re.compile(r"\w+").match(src, i).end()
            start = False
            continue
        if c == "{":
            stack.append({"type": "", "line": 0, "labels": []})
            start = True
        elif c == "}":
            if not stack:
                raise ValueError("one } too many")
            o = stack.pop()
            t = o["type"]
            group = next((g for g in reversed(stack) if g["type"] == "SettingGroup"), {})
            name, _, words = o.get("find", "").partition("|")
            title = o.get("title") or name.strip()
            if t == "SettingGroup" or (ROW.search(t) and t not in NOT_ROWS):
                if re.match(r"(No|None|Nothing) |.* isn't installed$", title):
                    pass                     # says that something is missing: not a setting
                elif title:
                    e = {"type": t, "title": title, "group": group.get("title", ""),
                         "words": " ".join([words.strip(), name.strip() if name.strip() != title else ""] + o["labels"]).strip()}
                    for k in ("icon", "sub", "key", "option"):
                        if o.get(k):
                            e[k] = o[k]
                    entries.append(e)
                elif "title" in o.get("dynamic", ()):
                    unnamed.append(o["line"])
            start = True
        else:
            start = c == ";"
        i += 1
    if stack:
        raise ValueError("a { isn't closed")
    return entries, unnamed


def main():
    check = "--check" in sys.argv
    files = [(os.path.basename(f)[:-8].lower(), "", f) for f in sorted(glob.glob(PAGES + "/*Page.qml"))]
    for f in sorted(glob.glob(PLUGINS + "/*/plugin.json")):
        try:
            p = json.load(open(f, encoding="utf-8"))
            s = p.get("settings")
            s = s.get("file") if isinstance(s, dict) else s
        except (OSError, ValueError, AttributeError):
            continue
        if isinstance(s, str) and s:
            files.append(("plugins", os.path.basename(os.path.dirname(f)), os.path.join(os.path.dirname(f), s)))
    out, bad = [], 0
    for page, plugin, f in files:
        if page == "home":
            continue
        try:
            entries, unnamed = parse(open(f, encoding="utf-8").read())
        except (OSError, ValueError, IndexError) as e:      # one odd plugin never breaks the search
            bad += not plugin
            print(f"{f}: {e}", file=sys.stderr)
            continue
        if check and not plugin:
            for n in unnamed:
                print(f"{os.path.basename(f)}:{n}: title isn't plain text: add find: \"name | words\"")
        for e in entries:
            out.append(dict(e, page=page, plugin=plugin))
    if check:
        print(len(out), "settings can be found")
        sys.exit(1 if bad else 0)
    json.dump(out, sys.stdout, ensure_ascii=False)


main()
