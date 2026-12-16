#!/usr/bin/env python3
"""NullRoot-Shell app colours: paints other apps with the shell's palette.

  apps_theme.py apply [groups]   write the themes (groups: gtk,qt,firefox,extra; default all)
  apps_theme.py off <group>      take a group's theme away again

Reads the palette theme.py saved to ~/.local/state/nullroot/palette.json.
Each app keeps its own settings; NullRoot only adds a file it owns and one
line that loads it, and takes both away again when switched off.

  gtk      GTK 3 / GTK 4 (libadwaita) colours, light/dark preference.
           Firefox on its "System theme" follows these too.
  qt       KDE colour scheme (Dolphin, KDE Connect…) + qt6ct / qt5ct palettes
  firefox  userChrome.css: rounded M3 tabs and toolbar in the palette
  browser  Brave / Chromium / Chrome / Vivaldi / Edge theme colour and light/dark
  extra    Discord (Vesktop / Vencord), VS Code, Spotify (spicetify)
"""
import configparser
import glob
import json
import os
import re
import shutil
import subprocess
import sys

HOME = os.path.expanduser("~")
STATE = os.path.join(HOME, ".local", "state", "nullroot")
PALETTE = os.path.join(STATE, "palette.json")
MARK = "NullRoot-Shell"


# ── helpers ──
def rgb(hx):
    hx = hx.lstrip("#")
    return tuple(int(hx[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    """a → b by t (0..1), hex in and out."""
    ra, rb = rgb(a), rgb(b)
    return "#" + "".join(f"{round(x + (y - x) * t):02x}" for x, y in zip(ra, rb))


def rgba(hx, a):
    r, g, b = rgb(hx)
    return f"rgba({r}, {g}, {b}, {a})"


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(text)


def add_import(path, line):
    """Put `line` at the top of `path` once, keeping what's there."""
    old = open(path).read() if os.path.exists(path) else ""
    if line in old:
        return
    write(path, line + "\n" + old)


def drop_import(path, line):
    if not os.path.exists(path):
        return
    lines = [l for l in open(path).read().split("\n") if l.strip() != line]
    text = "\n".join(lines)
    if text.strip():
        write(path, text)
    else:
        os.remove(path)


def remove(path):
    if os.path.isdir(path):
        shutil.rmtree(path, ignore_errors=True)
    elif os.path.exists(path):
        os.remove(path)


def load():
    with open(PALETTE) as f:
        p = json.load(f)
    return p["colors"], p["base16"], p.get("mode", "dark")


# ── GTK ──
GTK_IMPORT = "@import 'nullroot.css';"


def gtk_css(c, dark):
    d = {
        # libadwaita (GTK 4) and adw-gtk3 names
        "accent_color": c["primary"], "accent_bg_color": c["primary"], "accent_fg_color": c["on_primary"],
        "destructive_color": c["error"], "destructive_bg_color": c["error"], "destructive_fg_color": c["on_error"],
        "error_color": c["error"], "error_bg_color": c["error"], "error_fg_color": c["on_error"],
        "success_color": c["tertiary"], "warning_color": c["secondary"],
        "window_bg_color": c["surface"], "window_fg_color": c["on_surface"],
        "view_bg_color": c["surface_container_low"], "view_fg_color": c["on_surface"],
        "headerbar_bg_color": c["surface_container"], "headerbar_fg_color": c["on_surface"],
        "headerbar_backdrop_color": c["surface"], "headerbar_shade_color": rgba(c["shadow"], 0.25),
        "headerbar_border_color": c["outline_variant"],
        "sidebar_bg_color": c["surface_container"], "sidebar_fg_color": c["on_surface"],
        "sidebar_backdrop_color": c["surface_container_low"], "sidebar_border_color": c["outline_variant"],
        "secondary_sidebar_bg_color": c["surface_container_low"], "secondary_sidebar_fg_color": c["on_surface"],
        "card_bg_color": c["surface_container_high"], "card_fg_color": c["on_surface"],
        "card_shade_color": rgba(c["shadow"], 0.2),
        "dialog_bg_color": c["surface_container_high"], "dialog_fg_color": c["on_surface"],
        "popover_bg_color": c["surface_container_high"], "popover_fg_color": c["on_surface"],
        "thumbnail_bg_color": c["surface_container_high"], "thumbnail_fg_color": c["on_surface"],
        "shade_color": rgba(c["shadow"], 0.3), "scrollbar_outline_color": c["outline_variant"],
        # GTK 3 Adwaita names
        "theme_bg_color": c["surface"], "theme_fg_color": c["on_surface"],
        "theme_base_color": c["surface_container_low"], "theme_text_color": c["on_surface"],
        "theme_selected_bg_color": c["primary"], "theme_selected_fg_color": c["on_primary"],
        "theme_unfocused_bg_color": c["surface"], "theme_unfocused_fg_color": c["on_surface_variant"],
        "insensitive_bg_color": c["surface_container"], "insensitive_fg_color": c["outline"],
        "borders": c["outline_variant"], "unfocused_borders": c["outline_variant"],
    }
    lines = [f"/* {MARK}: colours from your wallpaper. Regenerated on every change; edit gtk.css instead. */"]
    lines += [f"@define-color {k} {v};" for k, v in d.items()]
    return "\n".join(lines) + "\n"


def gtk_apply(c, mode):
    dark = mode == "dark"
    css = gtk_css(c, dark)
    for ver in ("gtk-3.0", "gtk-4.0"):
        d = os.path.join(HOME, ".config", ver)
        write(os.path.join(d, "nullroot.css"), css)
        add_import(os.path.join(d, "gtk.css"), GTK_IMPORT)
    # light / dark preference for GTK 4, portals and Firefox
    gs = lambda *a: subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", *a], capture_output=True)
    gs("color-scheme", "prefer-dark" if dark else "default")
    # adw-gtk3 makes GTK 3 apps look like libadwaita ones (and take every colour above)
    if os.path.isdir("/usr/share/themes/adw-gtk3"):
        gs("gtk-theme", "adw-gtk3-dark" if dark else "adw-gtk3")
    ini = os.path.join(HOME, ".config", "gtk-3.0", "settings.ini")
    cp = configparser.ConfigParser(strict=False, interpolation=None)
    cp.optionxform = str
    if os.path.exists(ini):
        cp.read(ini)
    if not cp.has_section("Settings"):
        cp.add_section("Settings")
    cp.set("Settings", "gtk-application-prefer-dark-theme", "1" if dark else "0")
    with open(ini, "w") as f:
        cp.write(f, space_around_delimiters=False)


def gtk_off():
    for ver in ("gtk-3.0", "gtk-4.0"):
        d = os.path.join(HOME, ".config", ver)
        drop_import(os.path.join(d, "gtk.css"), GTK_IMPORT)
        remove(os.path.join(d, "nullroot.css"))


# ── Qt / KDE ──
def kde_sections(c):
    def rgb3(hx):
        return ",".join(str(v) for v in rgb(hx))

    def block(bg, alt, fg, inactive_fg):
        return {
            "BackgroundNormal": rgb3(bg), "BackgroundAlternate": rgb3(alt),
            "ForegroundNormal": rgb3(fg), "ForegroundInactive": rgb3(inactive_fg),
            "ForegroundActive": rgb3(c["primary"]), "ForegroundLink": rgb3(c["primary"]),
            "ForegroundVisited": rgb3(c["tertiary"]), "ForegroundNegative": rgb3(c["error"]),
            "ForegroundNeutral": rgb3(c["secondary"]), "ForegroundPositive": rgb3(c["tertiary"]),
            "DecorationFocus": rgb3(c["primary"]), "DecorationHover": rgb3(c["primary"]),
        }
    s = {
        "Colors:Window": block(c["surface"], c["surface_container_low"], c["on_surface"], c["on_surface_variant"]),
        "Colors:View": block(c["surface_container_low"], c["surface_container"], c["on_surface"], c["on_surface_variant"]),
        "Colors:Button": block(c["surface_container_high"], c["surface_container_highest"], c["on_surface"], c["on_surface_variant"]),
        "Colors:Selection": block(c["primary"], c["primary_container"], c["on_primary"], c["on_primary_container"]),
        "Colors:Tooltip": block(c["inverse_surface"], c["inverse_surface"], c["inverse_on_surface"], c["inverse_on_surface"]),
        "Colors:Complementary": block(c["surface_container_highest"], c["surface_container_high"], c["on_surface"], c["on_surface_variant"]),
        "Colors:Header": block(c["surface_container"], c["surface_container_low"], c["on_surface"], c["on_surface_variant"]),
        "Colors:Header][Inactive": block(c["surface"], c["surface"], c["on_surface_variant"], c["outline"]),
    }
    s["WM"] = {"activeBackground": rgb3(c["surface_container"]), "activeForeground": rgb3(c["on_surface"]),
               "inactiveBackground": rgb3(c["surface"]), "inactiveForeground": rgb3(c["on_surface_variant"])}
    return s


def write_ini(path, sections, general=None):
    cp = configparser.ConfigParser(strict=False, interpolation=None)
    cp.optionxform = str
    if os.path.exists(path):
        try:
            cp.read(path)
        except configparser.Error:
            pass
    for name, kv in sections.items():
        if not cp.has_section(name):
            cp.add_section(name)
        for k, v in kv.items():
            cp.set(name, k, v)
    if general:
        if not cp.has_section("General"):
            cp.add_section("General")
        for k, v in general.items():
            cp.set("General", k, v)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        cp.write(f, space_around_delimiters=False)


def qt_palette(c):
    """QPalette roles in order, as qt6ct / qt5ct want them."""
    roles = [c["on_surface"], c["surface_container_high"], c["surface_container_highest"], c["surface_container_high"],
             c["surface_container_lowest"], c["surface_container"], c["on_surface"], c["on_primary"],
             c["on_surface"], c["surface_container_low"], c["surface"], c["shadow"],
             c["primary"], c["on_primary"], c["primary"], c["tertiary"],
             c["surface_container"], c["surface"], c["inverse_surface"], c["inverse_on_surface"],
             c["on_surface_variant"], c["primary"]]
    act = ", ".join("#ff" + h.lstrip("#") for h in roles)
    dis = ", ".join("#ff" + mix(h, c["surface"], 0.55).lstrip("#") for h in roles)
    return f"[ColorScheme]\nactive_colors={act}\ndisabled_colors={dis}\ninactive_colors={act}\n"


def qt_apply(c, mode):
    sec = kde_sections(c)
    scheme = os.path.join(HOME, ".local", "share", "color-schemes", "NullRoot.colors")
    write_ini(scheme, sec, {"ColorScheme": "NullRoot", "Name": "NullRoot"})
    kg = os.path.join(HOME, ".config", "kdeglobals")
    # keep the user's own file once (never one we wrote ourselves)
    if os.path.exists(kg) and not os.path.exists(kg + ".nullroot-backup") and "ColorScheme=NullRoot" not in open(kg).read():
        shutil.copy(kg, kg + ".nullroot-backup")
    write_ini(kg, sec, {"ColorScheme": "NullRoot"})
    # KDE apps (Dolphin, Ark, Konsole…) pick their own scheme; outside Plasma
    # an unset one means Breeze Light, so name ours for them
    write_ini(kg, {"UiSettings": {"ColorScheme": "NullRoot"}})
    pal = qt_palette(c)
    for ct in ("qt6ct", "qt5ct"):
        d = os.path.join(HOME, ".config", ct)
        path = os.path.join(d, "colors", "NullRoot.conf")
        write(path, pal)
        write_ini(os.path.join(d, ct + ".conf"),
                  {"Appearance": {"custom_palette": "true", "color_scheme_path": path,
                                  "style": "Fusion", "standard_dialogs": "xdgdesktopportal"}})


def qt_off():
    remove(os.path.join(HOME, ".local", "share", "color-schemes", "NullRoot.colors"))
    kg = os.path.join(HOME, ".config", "kdeglobals")
    if os.path.exists(kg + ".nullroot-backup"):
        shutil.move(kg + ".nullroot-backup", kg)
    elif os.path.exists(kg):
        # we made it: take only our parts out, keep anything apps wrote since
        cp = configparser.ConfigParser(strict=False, interpolation=None)
        cp.optionxform = str
        cp.read(kg)
        for s in list(cp.sections()):
            if s.startswith("Colors:") or s == "WM":
                cp.remove_section(s)
        if cp.has_section("UiSettings"):
            cp.remove_option("UiSettings", "ColorScheme")
            if not cp.options("UiSettings"):
                cp.remove_section("UiSettings")
        if cp.has_section("General"):
            cp.remove_option("General", "ColorScheme")
            if not cp.options("General"):
                cp.remove_section("General")
        if cp.sections():
            with open(kg, "w") as f:
                cp.write(f, space_around_delimiters=False)
        else:
            os.remove(kg)
    for ct in ("qt6ct", "qt5ct"):
        d = os.path.join(HOME, ".config", ct)
        remove(os.path.join(d, "colors", "NullRoot.conf"))
        conf = os.path.join(d, ct + ".conf")
        if os.path.exists(conf):
            cp = configparser.ConfigParser(strict=False, interpolation=None)
            cp.optionxform = str
            cp.read(conf)
            if cp.has_section("Appearance"):
                cp.set("Appearance", "custom_palette", "false")
            with open(conf, "w") as f:
                cp.write(f, space_around_delimiters=False)


# ── Firefox ──
FF_IMPORT = '@import url("nullroot.css");'


def firefox_profiles():
    out = []
    for root in (os.path.join(HOME, ".config", "mozilla", "firefox"), os.path.join(HOME, ".mozilla", "firefox")):
        ini = os.path.join(root, "profiles.ini")
        if not os.path.exists(ini):
            continue
        cp = configparser.ConfigParser(strict=False, interpolation=None)
        cp.read(ini)
        for s in cp.sections():
            if s.startswith("Profile") and cp.has_option(s, "Path"):
                p = cp.get(s, "Path")
                p = os.path.join(root, p) if cp.get(s, "IsRelative", fallback="1") == "1" else p
                if os.path.isdir(p):
                    out.append(p)
    return out


def firefox_css(c, mode):
    return f"""/* {MARK}: Firefox in your wallpaper colours, Material 3 shapes. Regenerated on every change. */
:root, #main-window {{
  --nr-surface: {c['surface']};
  --nr-container: {c['surface_container']};
  --nr-container-high: {c['surface_container_high']};
  --nr-container-highest: {c['surface_container_highest']};
  --nr-on-surface: {c['on_surface']};
  --nr-on-variant: {c['on_surface_variant']};
  --nr-primary: {c['primary']};
  --nr-on-primary: {c['on_primary']};
  --nr-secondary-container: {c['secondary_container']};
  --nr-on-secondary-container: {c['on_secondary_container']};
  --nr-outline: {c['outline_variant']};

  --lwt-accent-color: var(--nr-container) !important;
  --lwt-inactive-accent-color: var(--nr-surface) !important;
  --lwt-text-color: var(--nr-on-surface) !important;
  --toolbar-bgcolor: var(--nr-surface) !important;
  --toolbar-color: var(--nr-on-surface) !important;
  --toolbar-field-background-color: var(--nr-container-high) !important;
  --toolbar-field-focus-background-color: var(--nr-container-highest) !important;
  --toolbar-field-color: var(--nr-on-surface) !important;
  --toolbar-field-focus-color: var(--nr-on-surface) !important;
  --toolbar-field-border-color: transparent !important;
  --toolbar-field-focus-border-color: var(--nr-primary) !important;
  --tab-selected-bgcolor: var(--nr-secondary-container) !important;
  --tab-selected-textcolor: var(--nr-on-secondary-container) !important;
  --tab-hover-background-color: var(--nr-container-high) !important;
  --arrowpanel-background: var(--nr-container-high) !important;
  --arrowpanel-color: var(--nr-on-surface) !important;
  --arrowpanel-border-color: var(--nr-outline) !important;
  --arrowpanel-border-radius: 20px !important;
  --panel-separator-color: var(--nr-outline) !important;
  --focus-outline-color: var(--nr-primary) !important;
  --button-primary-bgcolor: var(--nr-primary) !important;
  --button-primary-color: var(--nr-on-primary) !important;
  --sidebar-background-color: var(--nr-container) !important;
  --sidebar-text-color: var(--nr-on-surface) !important;
  --chrome-content-separator-color: transparent !important;
  --toolbarbutton-border-radius: 999px !important;
  --tab-border-radius: 999px !important;
}}
#navigator-toolbox {{ background-color: var(--nr-container) !important; border-bottom: none !important; }}
#nav-bar, #PersonalToolbar {{ background-color: var(--nr-container) !important; }}
.tab-background {{ border-radius: 999px !important; margin-block: 5px !important; }}
.tab-background[selected] {{ background: var(--nr-secondary-container) !important; box-shadow: none !important; }}
.tabbrowser-tab[selected] .tab-label {{ color: var(--nr-on-secondary-container) !important; font-weight: 600; }}
#urlbar-background {{ border-radius: 999px !important; }}
#urlbar[focused] > #urlbar-background {{ outline: 2px solid var(--nr-primary) !important; }}
#urlbar[open] > #urlbar-background {{ border-radius: 22px !important; }}
.urlbarView-row[selected] {{ background: var(--nr-secondary-container) !important; border-radius: 14px !important; }}
menupopup, panel {{ --panel-border-radius: 16px !important; }}
#tabbrowser-tabpanels, browser {{ background-color: var(--nr-surface) !important; }}
"""


def firefox_apply(c, mode):
    for p in firefox_profiles():
        chrome = os.path.join(p, "chrome")
        write(os.path.join(chrome, "nullroot.css"), firefox_css(c, mode))
        add_import(os.path.join(chrome, "userChrome.css"), FF_IMPORT)
        # Firefox only reads userChrome.css with this on
        ujs = os.path.join(p, "user.js")
        pref = 'user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);'
        old = open(ujs).read() if os.path.exists(ujs) else ""
        if pref not in old:
            write(ujs, old + ("" if old.endswith("\n") or not old else "\n") + f"// {MARK}: lets the NullRoot look load\n" + pref + "\n")


def firefox_off():
    for p in firefox_profiles():
        chrome = os.path.join(p, "chrome")
        drop_import(os.path.join(chrome, "userChrome.css"), FF_IMPORT)
        remove(os.path.join(chrome, "nullroot.css"))


# ── Brave / Chromium ──
# Chromium-based browsers take a theme colour on the command line. NullRoot
# keeps it in the browser's own flags file (read on every start) and pushes it
# to a running browser at once.
CHROMIUMS = {  # binary: flags file in ~/.config
    "brave-origin": "brave-origin-flags.conf", "brave": "brave-flags.conf", "chromium": "chromium-flags.conf",
    "google-chrome-stable": "chrome-flags.conf", "vivaldi-stable": "vivaldi-stable.conf",
    "microsoft-edge-stable": "microsoft-edge-stable-flags.conf", "helium-browser": "helium-browser-flags.conf",
}
FLAG_MARK = "# NullRoot-Shell colours (Settings → Theme & colours → App colours)"


def _flag_lines(path):
    if not os.path.exists(path):
        return []
    lines = open(path).read().split("\n")
    out, skip = [], False
    for l in lines:
        if l.strip() == FLAG_MARK:
            skip = True
            continue
        if skip and l.startswith("--set-"):
            continue
        skip = False
        out.append(l)
    while out and not out[-1].strip():
        out.pop()
    return out


def running(exe):
    """Is this browser open? Looks at each process's own program path only."""
    for pid in os.listdir("/proc"):
        if not pid.isdigit():
            continue
        try:
            argv0 = open(f"/proc/{pid}/cmdline", "rb").read().split(b"\0")[0].decode(errors="replace")
        except OSError:
            continue
        if exe in argv0 and not argv0.endswith((".py", "sh")):
            return True
    return False


def browser_apply(c, mode):
    r, g, b = rgb(c["primary_container"] if mode == "dark" else c["primary"])
    scheme = "dark" if mode == "dark" else "light"
    flags = [f"--set-theme-color={r},{g},{b}", f"--set-color-scheme={scheme}"]
    for exe, conf in CHROMIUMS.items():
        if not shutil.which(exe):
            continue
        path = os.path.join(HOME, ".config", conf)
        keep = _flag_lines(path)
        write(path, "\n".join(keep + ([""] if keep else []) + [FLAG_MARK] + flags) + "\n")
        # running? hand it the colour now (no new window)
        if running(exe):
            subprocess.Popen([exe, "--no-startup-window", *flags], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def browser_off():
    for exe, conf in CHROMIUMS.items():
        path = os.path.join(HOME, ".config", conf)
        if not os.path.exists(path):
            continue
        keep = _flag_lines(path)
        if any(l.strip() for l in keep):
            write(path, "\n".join(keep) + "\n")
        else:
            os.remove(path)
        if shutil.which(exe) and running(exe):
            subprocess.Popen([exe, "--no-startup-window", "--set-default-theme"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


# ── Discord, VS Code, Spotify ──
def discord_css(c):
    return f"""/**
 * @name NullRoot
 * @description Discord in your NullRoot wallpaper colours. Regenerated on every change.
 * @author NullRoot-Shell
 * @version 1.0.0
 */
:root, .theme-dark, .theme-light, .visual-refresh {{
  --background-primary: {c['surface']};
  --background-secondary: {c['surface_container']};
  --background-secondary-alt: {c['surface_container_high']};
  --background-tertiary: {c['surface_container_low']};
  --background-floating: {c['surface_container_high']};
  --background-base-low: {c['surface']};
  --background-base-lower: {c['surface_container_low']};
  --background-base-lowest: {c['surface_container_lowest']};
  --background-surface-high: {c['surface_container_high']};
  --background-surface-higher: {c['surface_container_highest']};
  --background-modifier-hover: {rgba(c['on_surface'], 0.06)};
  --background-modifier-selected: {c['secondary_container']};
  --background-modifier-active: {rgba(c['on_surface'], 0.1)};
  --channeltextarea-background: {c['surface_container_high']};
  --modal-background: {c['surface_container_high']};
  --text-normal: {c['on_surface']};
  --text-default: {c['on_surface']};
  --text-muted: {c['on_surface_variant']};
  --header-primary: {c['on_surface']};
  --header-secondary: {c['on_surface_variant']};
  --interactive-normal: {c['on_surface_variant']};
  --interactive-hover: {c['on_surface']};
  --interactive-active: {c['primary']};
  --channels-default: {c['on_surface_variant']};
  --text-link: {c['primary']};
  --brand-500: {c['primary']};
  --brand-560: {c['primary']};
  --brand-experiment: {c['primary']};
  --button-filled-brand-background: {c['primary']};
  --button-filled-brand-text: {c['on_primary']};
  --scrollbar-auto-thumb: {c['outline_variant']};
  --scrollbar-thin-thumb: {c['outline_variant']};
}}
"""


def vscode_theme(c, mode):
    dark = mode == "dark"
    colors = {
        "editor.background": c["surface"], "editor.foreground": c["on_surface"],
        "editorLineNumber.foreground": c["outline"], "editorLineNumber.activeForeground": c["primary"],
        "editor.selectionBackground": rgba(c["primary"], 0.3),
        "editorCursor.foreground": c["primary"], "editor.lineHighlightBackground": c["surface_container_low"],
        "sideBar.background": c["surface_container_low"], "sideBar.foreground": c["on_surface_variant"],
        "activityBar.background": c["surface_container"], "activityBar.foreground": c["primary"],
        "activityBarBadge.background": c["primary"], "activityBarBadge.foreground": c["on_primary"],
        "titleBar.activeBackground": c["surface_container"], "titleBar.activeForeground": c["on_surface"],
        "statusBar.background": c["surface_container"], "statusBar.foreground": c["on_surface_variant"],
        "tab.activeBackground": c["surface"], "tab.inactiveBackground": c["surface_container_low"],
        "tab.activeForeground": c["on_surface"], "tab.inactiveForeground": c["on_surface_variant"],
        "tab.activeBorderTop": c["primary"], "editorGroupHeader.tabsBackground": c["surface_container_low"],
        "panel.background": c["surface_container_low"], "terminal.background": c["surface_container_low"],
        "input.background": c["surface_container_high"], "input.foreground": c["on_surface"],
        "button.background": c["primary"], "button.foreground": c["on_primary"],
        "focusBorder": c["primary"], "list.activeSelectionBackground": c["secondary_container"],
        "list.activeSelectionForeground": c["on_secondary_container"], "list.hoverBackground": c["surface_container_high"],
        "dropdown.background": c["surface_container_high"], "widget.shadow": rgba(c["shadow"], 0.4),
        "editorWidget.background": c["surface_container_high"], "badge.background": c["primary"], "badge.foreground": c["on_primary"],
    }
    colors = {k: (v if v.startswith("#") else hexa(v)) for k, v in colors.items()}
    tokens = [
        {"scope": ["comment"], "settings": {"foreground": c["outline"], "fontStyle": "italic"}},
        {"scope": ["keyword", "storage", "keyword.control"], "settings": {"foreground": c["primary"]}},
        {"scope": ["string"], "settings": {"foreground": c["tertiary"]}},
        {"scope": ["constant.numeric", "constant.language"], "settings": {"foreground": c["secondary"]}},
        {"scope": ["entity.name.function", "support.function"], "settings": {"foreground": mix(c["primary"], c["on_surface"], 0.35)}},
        {"scope": ["entity.name.type", "support.type", "entity.name.class"], "settings": {"foreground": mix(c["tertiary"], c["on_surface"], 0.3)}},
        {"scope": ["variable"], "settings": {"foreground": c["on_surface"]}},
    ]
    return {"name": "NullRoot", "type": "dark" if dark else "light", "colors": colors, "tokenColors": tokens}


def hexa(rgba_str):
    """rgba(r, g, b, a) → #rrggbbaa (VS Code wants hex)."""
    nums = rgba_str[rgba_str.index("(") + 1:-1].split(",")
    r, g, b, a = int(nums[0]), int(nums[1]), int(nums[2]), float(nums[3])
    return f"#{r:02x}{g:02x}{b:02x}{round(a * 255):02x}"


def spicetify_ini(c):
    h = lambda k: c[k].lstrip("#")
    return f"""; {MARK}: Spotify in your wallpaper colours (spicetify config current_theme NullRoot)
[NullRoot]
text               = {h('on_surface')}
subtext            = {h('on_surface_variant')}
main               = {h('surface')}
sidebar            = {h('surface_container_low')}
player             = {h('surface_container')}
card               = {h('surface_container_high')}
shadow             = {h('shadow')}
selected-row       = {h('on_surface')}
button             = {h('primary')}
button-active      = {h('primary')}
button-disabled    = {h('outline')}
tab-active         = {h('secondary_container')}
notification       = {h('primary')}
notification-error = {h('error')}
misc               = {h('outline_variant')}
"""


EXTRA_PATHS = {
    "discord": [os.path.join(HOME, ".config", "vesktop", "themes", "nullroot.theme.css"),
                os.path.join(HOME, ".config", "Vencord", "themes", "nullroot.theme.css")],
    "vscode": [os.path.join(HOME, d, "extensions", "nullroot.nullroot-theme-1.0.0") for d in (".vscode", ".vscode-oss")],
    "spotify": [os.path.join(HOME, ".config", "spicetify", "Themes", "NullRoot")],
    "btop": [os.path.join(HOME, ".config", "btop", "themes", "nullroot.theme")],
    "nvim": [os.path.join(HOME, ".config", "nvim", "colors", "nullroot.lua")],
}


def btop_theme(c):
    g = lambda k: c[k]
    pairs = {
        "main_bg": "", "main_fg": g("on_surface"), "title": g("on_surface"), "hi_fg": g("primary"),
        "selected_bg": g("secondary_container"), "selected_fg": g("on_secondary_container"), "inactive_fg": g("outline"),
        "graph_text": g("on_surface_variant"), "meter_bg": g("surface_container_highest"), "proc_misc": g("tertiary"),
        "cpu_box": g("primary"), "mem_box": g("tertiary"), "net_box": g("secondary"), "proc_box": g("outline"),
        "div_line": g("outline_variant"),
        "temp_start": g("primary"), "temp_mid": g("tertiary"), "temp_end": g("error"),
        "cpu_start": g("primary"), "cpu_mid": g("tertiary"), "cpu_end": g("error"),
        "free_start": g("secondary"), "free_mid": g("secondary"), "free_end": g("primary"),
        "cached_start": g("tertiary"), "cached_mid": g("tertiary"), "cached_end": g("primary"),
        "available_start": g("primary"), "available_mid": g("primary"), "available_end": g("tertiary"),
        "used_start": g("primary"), "used_mid": g("tertiary"), "used_end": g("error"),
        "download_start": g("secondary"), "download_mid": g("primary"), "download_end": g("tertiary"),
        "upload_start": g("tertiary"), "upload_mid": g("primary"), "upload_end": g("error"),
        "process_start": g("primary"), "process_mid": g("tertiary"), "process_end": g("error"),
    }
    return f"# {MARK}: btop in your wallpaper colours\n" + "".join(f'theme[{k}]="{v}"\n' for k, v in pairs.items())


def nvim_scheme(c, mode):
    """A small Neovim colorscheme: :colorscheme nullroot"""
    hl = {
        "Normal": (c["on_surface"], c["surface"]), "NormalFloat": (c["on_surface"], c["surface_container_high"]),
        "FloatBorder": (c["outline"], c["surface_container_high"]), "CursorLine": (None, c["surface_container_low"]),
        "LineNr": (c["outline"], None), "CursorLineNr": (c["primary"], None), "Visual": (None, c["secondary_container"]),
        "Pmenu": (c["on_surface"], c["surface_container_high"]), "PmenuSel": (c["on_primary"], c["primary"]),
        "StatusLine": (c["on_surface"], c["surface_container"]), "StatusLineNC": (c["outline"], c["surface_container_low"]),
        "WinSeparator": (c["outline_variant"], None), "Search": (c["on_tertiary"], c["tertiary"]),
        "Comment": (c["outline"], None), "String": (c["tertiary"], None), "Number": (c["secondary"], None),
        "Constant": (c["secondary"], None), "Keyword": (c["primary"], None), "Statement": (c["primary"], None),
        "Function": (mix(c["primary"], c["on_surface"], 0.35), None), "Type": (mix(c["tertiary"], c["on_surface"], 0.3), None),
        "Identifier": (c["on_surface"], None), "Special": (c["tertiary"], None), "PreProc": (c["secondary"], None),
        "Error": (c["error"], None), "DiagnosticError": (c["error"], None), "DiagnosticWarn": (c["secondary"], None),
        "DiagnosticInfo": (c["primary"], None), "DiagnosticHint": (c["tertiary"], None),
        "SignColumn": (None, c["surface"]), "EndOfBuffer": (c["surface"], None), "MatchParen": (c["primary"], c["surface_container_highest"]),
    }
    lines = [f"-- {MARK}: Neovim in your wallpaper colours. Regenerated on every change.",
             "vim.cmd('hi clear')", "vim.g.colors_name = 'nullroot'", f"vim.o.background = '{mode}'"]
    for name, (fg, bg) in hl.items():
        parts = ([f"fg = '{fg}'"] if fg else []) + ([f"bg = '{bg}'"] if bg else [])
        lines.append(f"vim.api.nvim_set_hl(0, '{name}', {{ {', '.join(parts)} }})")
    return "\n".join(lines) + "\n"


def extra_apply(c, mode):
    # btop: own theme file, picked in btop.conf only if btop is set up already
    bdir = os.path.join(HOME, ".config", "btop")
    write(os.path.join(bdir, "themes", "nullroot.theme"), btop_theme(c))
    bconf = os.path.join(bdir, "btop.conf")
    if os.path.exists(bconf):
        txt = open(bconf).read()
        if "nullroot.theme" not in txt:
            txt = re.sub(r'^color_theme\s*=.*$', f'color_theme = "{os.path.join(bdir, "themes", "nullroot.theme")}"', txt, flags=re.M)
            write(bconf, txt)
    # Neovim: a colorscheme you can pick (:colorscheme nullroot)
    if shutil.which("nvim") or os.path.isdir(os.path.join(HOME, ".config", "nvim")):
        write(os.path.join(HOME, ".config", "nvim", "colors", "nullroot.lua"), nvim_scheme(c, mode))
    css = discord_css(c)
    for p in EXTRA_PATHS["discord"]:
        write(p, css)
    pkg = {"name": "nullroot-theme", "displayName": "NullRoot", "publisher": "nullroot", "version": "1.0.0",
           "description": "Your NullRoot-Shell wallpaper colours", "engines": {"vscode": "^1.60.0"},
           "categories": ["Themes"],
           "contributes": {"themes": [{"label": "NullRoot", "uiTheme": "vs-dark" if mode == "dark" else "vs",
                                       "path": "./themes/nullroot.json"}]}}
    for d in EXTRA_PATHS["vscode"]:
        if d.endswith(".vscode-oss/extensions/nullroot.nullroot-theme-1.0.0") and not os.path.isdir(os.path.dirname(d)):
            continue                    # only when Code - OSS is around
        write(os.path.join(d, "package.json"), json.dumps(pkg, indent=2))
        write(os.path.join(d, "themes", "nullroot.json"), json.dumps(vscode_theme(c, mode), indent=2))
    for d in EXTRA_PATHS["spotify"]:
        write(os.path.join(d, "color.ini"), spicetify_ini(c))
        if not os.path.exists(os.path.join(d, "user.css")):
            write(os.path.join(d, "user.css"), f"/* {MARK} */\n")
    if shutil.which("spicetify"):
        subprocess.run(["spicetify", "refresh", "-s"], capture_output=True)


def extra_off():
    for paths in EXTRA_PATHS.values():
        for p in paths:
            remove(p)


GROUPS = {"gtk": (gtk_apply, gtk_off), "qt": (qt_apply, qt_off),
          "firefox": (firefox_apply, firefox_off), "browser": (browser_apply, browser_off),
          "extra": (extra_apply, extra_off)}


def apply(groups, c=None, mode=None):
    if c is None:
        c, _, mode = load()
    done = []
    for g in groups:
        if g in GROUPS:
            try:
                GROUPS[g][0](c, mode)
                done.append(g)
            except Exception as e:                 # one app's trouble shouldn't stop the others
                print(f"{g}: {e}", file=sys.stderr)
    return done


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    cmd = sys.argv[1]
    groups = (sys.argv[2].split(",") if len(sys.argv) > 2 and sys.argv[2] else list(GROUPS))
    if cmd == "apply":
        print("applied: " + ",".join(apply(groups)))
    elif cmd == "off":
        for g in groups:
            if g in GROUPS:
                GROUPS[g][1]()
        print("off: " + ",".join(groups))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
