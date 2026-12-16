#!/usr/bin/env python3
"""NullRoot-Shell: ready-made colour themes (Settings → Theme & colours → Colours).

Each theme is its published palette (the hex values from the theme's own
spec), turned here into the same Material 3 roles matugen gives for a
wallpaper, plus base16 for the terminal. scripts/theme.py calls build().

  palettes.py list                      JSON for the settings page
  palettes.py show <id> [dark|light] [accent]   the roles, for checking

Palette values: Nord (Arctic Ice Studio), Gruvbox (morhetz), Nightfox /
Dayfox (EdenEast), Tokyo Night (enkia), Catppuccin, Dracula, Rosé Pine,
Everforest (sainnhe), Kanagawa (rebelot). Colours only; no code from them.
"""
import json
import sys

# A variant:
#   ladder  [deepest, deep, base, raised, raised more]  — dark: darker → lighter;
#           light: lighter → darker (the base is the window background)
#   fg, dim, outline    text, secondary text, lines
#   ansi    red green yellow blue magenta cyan orange (terminal + error)
#   accents the colours you can pick as the main one; primary / secondary /
#           tertiary name the defaults
PALETTES = [
    {"id": "nord", "name": "Nord", "desc": "Arctic, north-bluish",
     "dark": {"ladder": ["#21252e", "#272c36", "#2e3440", "#3b4252", "#434c5e"],
              "fg": "#eceff4", "dim": "#d8dee9", "outline": "#616e88",
              "ansi": ["#bf616a", "#a3be8c", "#ebcb8b", "#81a1c1", "#b48ead", "#88c0d0", "#d08770"],
              "accents": {"frost": "#88c0d0", "blue": "#81a1c1", "deep": "#5e81ac", "teal": "#8fbcbb",
                          "purple": "#b48ead", "green": "#a3be8c", "yellow": "#ebcb8b", "orange": "#d08770", "red": "#bf616a"},
              "primary": "frost", "secondary": "blue", "tertiary": "purple"},
     "light": {"ladder": ["#f8f9fb", "#f2f4f8", "#eceff4", "#e5e9f0", "#d8dee9"],
               "fg": "#2e3440", "dim": "#4c566a", "outline": "#7b88a1",
               "ansi": ["#bf616a", "#7d9a62", "#c19a4a", "#5e81ac", "#9a6f93", "#4c8e9c", "#c0714f"],
               "accents": {"deep": "#5e81ac", "blue": "#4c76a8", "teal": "#4c8e9c", "purple": "#9a6f93",
                           "green": "#7d9a62", "orange": "#c0714f", "red": "#bf616a"},
               "primary": "deep", "secondary": "teal", "tertiary": "purple"}},

    {"id": "gruvbox", "name": "Gruvbox", "desc": "Retro groove, warm",
     "dark": {"ladder": ["#1d2021", "#232323", "#282828", "#3c3836", "#504945"],
              "fg": "#ebdbb2", "dim": "#bdae93", "outline": "#7c6f64",
              "ansi": ["#fb4934", "#b8bb26", "#fabd2f", "#83a598", "#d3869b", "#8ec07c", "#fe8019"],
              "accents": {"yellow": "#fabd2f", "orange": "#fe8019", "red": "#fb4934", "green": "#b8bb26",
                          "aqua": "#8ec07c", "blue": "#83a598", "purple": "#d3869b"},
              "primary": "yellow", "secondary": "aqua", "tertiary": "orange"},
     "light": {"ladder": ["#f9f5d7", "#fbf1c7", "#fbf1c7", "#f2e5bc", "#ebdbb2"],
               "fg": "#3c3836", "dim": "#504945", "outline": "#928374",
               "ansi": ["#9d0006", "#79740e", "#b57614", "#076678", "#8f3f71", "#427b58", "#af3a03"],
               "accents": {"yellow": "#b57614", "orange": "#af3a03", "red": "#9d0006", "green": "#79740e",
                           "aqua": "#427b58", "blue": "#076678", "purple": "#8f3f71"},
               "primary": "orange", "secondary": "aqua", "tertiary": "purple"}},

    {"id": "nightfox", "name": "Nightfox", "desc": "Nightfox and Dayfox",
     "dark": {"ladder": ["#0f141c", "#131a24", "#192330", "#212e3f", "#29394f"],
              "fg": "#cdcecf", "dim": "#aeafb0", "outline": "#71839b",
              "ansi": ["#c94f6d", "#81b29a", "#dbc074", "#719cd6", "#9d79d6", "#63cdcf", "#f4a261"],
              "accents": {"blue": "#719cd6", "cyan": "#63cdcf", "magenta": "#9d79d6", "pink": "#d67ad2",
                          "green": "#81b29a", "yellow": "#dbc074", "orange": "#f4a261", "red": "#c94f6d"},
              "primary": "blue", "secondary": "cyan", "tertiary": "magenta"},
     "light": {"ladder": ["#fbf8f5", "#f6f2ee", "#f6f2ee", "#e4dcd4", "#dbd1c8"],
               "fg": "#3d2b5a", "dim": "#643f61", "outline": "#837a72",
               "ansi": ["#a5222f", "#396847", "#ac5402", "#2848a9", "#6e33ce", "#287980", "#955f61"],
               "accents": {"blue": "#2848a9", "cyan": "#287980", "magenta": "#6e33ce", "pink": "#a440b5",
                           "green": "#396847", "yellow": "#ac5402", "red": "#a5222f"},
               "primary": "blue", "secondary": "cyan", "tertiary": "magenta"}},

    {"id": "tokyonight", "name": "Tokyo Night", "desc": "Downtown lights at night",
     "dark": {"ladder": ["#13131a", "#16161e", "#1a1b26", "#24283b", "#292e42"],
              "fg": "#c0caf5", "dim": "#a9b1d6", "outline": "#565f89",
              "ansi": ["#f7768e", "#9ece6a", "#e0af68", "#7aa2f7", "#bb9af7", "#7dcfff", "#ff9e64"],
              "accents": {"blue": "#7aa2f7", "cyan": "#7dcfff", "purple": "#bb9af7", "magenta": "#ff007c",
                          "teal": "#1abc9c", "green": "#9ece6a", "yellow": "#e0af68", "orange": "#ff9e64", "red": "#f7768e"},
              "primary": "blue", "secondary": "cyan", "tertiary": "purple"},
     "light": {"ladder": ["#f0f0f3", "#e9e9ed", "#e1e2e7", "#d5d6db", "#c4c8da"],
               "fg": "#3760bf", "dim": "#6172b0", "outline": "#848cb5",
               "ansi": ["#f52a65", "#587539", "#8c6c3e", "#2e7de9", "#9854f1", "#007197", "#b15c00"],
               "accents": {"blue": "#2e7de9", "cyan": "#007197", "purple": "#9854f1", "magenta": "#7847bd",
                           "green": "#587539", "orange": "#b15c00", "red": "#f52a65"},
               "primary": "blue", "secondary": "cyan", "tertiary": "purple"}},

    {"id": "catppuccin", "name": "Catppuccin", "desc": "Mocha and Latte, soothing pastels",
     "dark": {"ladder": ["#11111b", "#181825", "#1e1e2e", "#313244", "#45475a"],
              "fg": "#cdd6f4", "dim": "#a6adc8", "outline": "#6c7086",
              "ansi": ["#f38ba8", "#a6e3a1", "#f9e2af", "#89b4fa", "#cba6f7", "#94e2d5", "#fab387"],
              "accents": {"mauve": "#cba6f7", "blue": "#89b4fa", "lavender": "#b4befe", "sapphire": "#74c7ec",
                          "sky": "#89dceb", "teal": "#94e2d5", "green": "#a6e3a1", "yellow": "#f9e2af",
                          "peach": "#fab387", "maroon": "#eba0ac", "red": "#f38ba8", "pink": "#f5c2e7",
                          "flamingo": "#f2cdcd", "rosewater": "#f5e0dc"},
              "primary": "mauve", "secondary": "blue", "tertiary": "pink"},
     "light": {"ladder": ["#f5f6f9", "#e6e9ef", "#eff1f5", "#dce0e8", "#ccd0da"],
               "fg": "#4c4f69", "dim": "#6c6f85", "outline": "#9ca0b0",
               "ansi": ["#d20f39", "#40a02b", "#df8e1d", "#1e66f5", "#8839ef", "#179299", "#fe640b"],
               "accents": {"mauve": "#8839ef", "blue": "#1e66f5", "lavender": "#7287fd", "sapphire": "#209fb5",
                           "sky": "#04a5e5", "teal": "#179299", "green": "#40a02b", "yellow": "#df8e1d",
                           "peach": "#fe640b", "maroon": "#e64553", "red": "#d20f39", "pink": "#ea76cb",
                           "flamingo": "#dd7878", "rosewater": "#dc8a78"},
               "primary": "mauve", "secondary": "blue", "tertiary": "pink"}},

    {"id": "dracula", "name": "Dracula", "desc": "Dark only",
     "dark": {"ladder": ["#191a21", "#21222c", "#282a36", "#343746", "#44475a"],
              "fg": "#f8f8f2", "dim": "#c9c9d1", "outline": "#6272a4",
              "ansi": ["#ff5555", "#50fa7b", "#f1fa8c", "#bd93f9", "#ff79c6", "#8be9fd", "#ffb86c"],
              "accents": {"purple": "#bd93f9", "pink": "#ff79c6", "cyan": "#8be9fd", "green": "#50fa7b",
                          "yellow": "#f1fa8c", "orange": "#ffb86c", "red": "#ff5555"},
              "primary": "purple", "secondary": "cyan", "tertiary": "pink"}},

    {"id": "rosepine", "name": "Rosé Pine", "desc": "Rosé Pine and Dawn",
     "dark": {"ladder": ["#13111e", "#16141f", "#191724", "#1f1d2e", "#26233a"],
              "fg": "#e0def4", "dim": "#908caa", "outline": "#6e6a86",
              "ansi": ["#eb6f92", "#31748f", "#f6c177", "#9ccfd8", "#c4a7e7", "#ebbcba", "#f6c177"],
              "accents": {"iris": "#c4a7e7", "foam": "#9ccfd8", "rose": "#ebbcba", "love": "#eb6f92",
                          "gold": "#f6c177", "pine": "#31748f"},
              "primary": "iris", "secondary": "foam", "tertiary": "rose"},
     "light": {"ladder": ["#fffaf3", "#fffaf3", "#faf4ed", "#f2e9e1", "#dfdad9"],
               "fg": "#575279", "dim": "#797593", "outline": "#9893a5",
               "ansi": ["#b4637a", "#286983", "#ea9d34", "#56949f", "#907aa9", "#d7827e", "#ea9d34"],
               "accents": {"iris": "#907aa9", "foam": "#56949f", "rose": "#d7827e", "love": "#b4637a",
                           "gold": "#ea9d34", "pine": "#286983"},
               "primary": "pine", "secondary": "foam", "tertiary": "iris"}},

    {"id": "everforest", "name": "Everforest", "desc": "Green and comfortable",
     "dark": {"ladder": ["#1e2326", "#232a2e", "#2d353b", "#343f44", "#3d484d"],
              "fg": "#d3c6aa", "dim": "#9da9a0", "outline": "#7a8478",
              "ansi": ["#e67e80", "#a7c080", "#dbbc7f", "#7fbbb3", "#d699b6", "#83c092", "#e69875"],
              "accents": {"green": "#a7c080", "aqua": "#83c092", "blue": "#7fbbb3", "purple": "#d699b6",
                          "yellow": "#dbbc7f", "orange": "#e69875", "red": "#e67e80"},
              "primary": "green", "secondary": "aqua", "tertiary": "orange"},
     "light": {"ladder": ["#fffbef", "#fdf6e3", "#fdf6e3", "#f4f0d9", "#efebd4"],
               "fg": "#5c6a72", "dim": "#829181", "outline": "#a6b0a0",
               "ansi": ["#f85552", "#8da101", "#dfa000", "#3a94c5", "#df69ba", "#35a77c", "#f57d26"],
               "accents": {"green": "#8da101", "aqua": "#35a77c", "blue": "#3a94c5", "purple": "#df69ba",
                           "yellow": "#dfa000", "orange": "#f57d26", "red": "#f85552"},
               "primary": "green", "secondary": "aqua", "tertiary": "orange"}},

    {"id": "kanagawa", "name": "Kanagawa", "desc": "Wave and Lotus, ink and paper",
     "dark": {"ladder": ["#16161d", "#1a1a22", "#1f1f28", "#2a2a37", "#363646"],
              "fg": "#dcd7ba", "dim": "#c8c093", "outline": "#727169",
              "ansi": ["#e46876", "#98bb6c", "#e6c384", "#7e9cd8", "#957fb8", "#7fb4ca", "#ffa066"],
              "accents": {"blue": "#7e9cd8", "violet": "#957fb8", "spring": "#7fb4ca", "aqua": "#6a9589",
                          "pink": "#d27e99", "green": "#98bb6c", "yellow": "#e6c384", "orange": "#ffa066", "red": "#e46876"},
              "primary": "blue", "secondary": "spring", "tertiary": "pink"},
     "light": {"ladder": ["#f6f1c8", "#f2ecbc", "#f2ecbc", "#e7dba0", "#e4d794"],
               "fg": "#545464", "dim": "#43436c", "outline": "#8a8980",
               "ansi": ["#c84053", "#6f894e", "#77713f", "#4d699b", "#624c83", "#597b75", "#cc6d00"],
               "accents": {"blue": "#4d699b", "violet": "#624c83", "aqua": "#597b75", "pink": "#b35b79",
                           "green": "#6f894e", "orange": "#cc6d00", "red": "#c84053"},
               "primary": "blue", "secondary": "aqua", "tertiary": "pink"}},
]


# ── colour maths ──
def rgb(h):
    h = h.lstrip("#")
    return [int(h[i:i + 2], 16) for i in (0, 2, 4)]


def hexc(c):
    return "#" + "".join(f"{max(0, min(255, round(v))):02x}" for v in c)


def mix(a, b, t):
    """t = 0 → a, 1 → b"""
    a, b = rgb(a), rgb(b)
    return hexc([a[i] + (b[i] - a[i]) * t for i in range(3)])


def lum(h):
    def ch(v):
        v /= 255
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (ch(v) for v in rgb(h))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    la, lb = sorted((lum(a), lum(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def on(colour, *choices):
    """the choice that reads best on colour"""
    return max(choices, key=lambda c: contrast(colour, c))


def find(pid):
    return next((p for p in PALETTES if p["id"] == pid), None)


def variant(p, mode):
    """the light variant if asked and there is one, else dark"""
    return p.get(mode) or p["dark"], (mode if p.get(mode) else "dark")


def build(pid, mode="dark", accent=""):
    """→ (Material 3 roles in matugen's snake_case, base16, the mode actually used)"""
    p = find(pid)
    if not p:
        raise SystemExit(f"no theme called {pid}")
    v, mode = variant(p, mode)
    deepest, deep, base, raised, raised2 = v["ladder"]
    fg, dim, outline = v["fg"], v["dim"], v["outline"]
    red, green, yellow, blue, magenta, cyan, orange = v["ansi"]
    acc = v["accents"]
    names = [v["primary"], v["secondary"], v["tertiary"]]
    if accent in acc and accent != names[0]:
        # the one you picked leads; the default lead moves to where your pick was, if it was one
        names = [accent] + [n if n != accent else names[0] for n in names[1:]]
    pri, sec, ter = (acc[n] for n in names)
    dark = mode == "dark"
    white, black = "#ffffff", "#000000"
    tint = 0.72 if dark else 0.8                 # how much base goes into a container

    def container(c):
        """c mixed into the base, a little further if its text wouldn't read"""
        t = tint
        while True:
            cont = mix(c, base, t)
            text = on(cont, mix(fg, c, 0.35), mix(c, fg if dark else black, 0.55), fg)
            if contrast(cont, text) >= 4.5 or t >= 0.95:
                return cont, text
            t += 0.03

    def family(name, c):
        cont, text = container(c)
        return {
            name: c,
            f"on_{name}": on(c, deepest, fg, white, black),
            f"{name}_container": cont,
            f"on_{name}_container": text,
            f"{name}_fixed": mix(c, white, 0.7),
            f"{name}_fixed_dim": mix(c, white, 0.35),
            f"on_{name}_fixed": mix(c, black, 0.8),
            f"on_{name}_fixed_variant": mix(c, black, 0.55),
        }

    roles = {}
    roles.update(family("primary", pri))
    roles.update(family("secondary", sec))
    roles.update(family("tertiary", ter))
    err_cont, err_text = container(red)
    roles.update({
        "error": red, "on_error": on(red, deepest, fg, white, black),
        "error_container": err_cont, "on_error_container": err_text,
        "background": base, "on_background": fg,
        "surface": base, "on_surface": fg,
        "surface_variant": raised, "on_surface_variant": dim,
        "surface_dim": deep if dark else raised,
        "surface_bright": raised2 if dark else deepest,
        "surface_container_lowest": deepest,
        "surface_container_low": deep,
        "surface_container": mix(base, raised, 0.45),
        "surface_container_high": raised,
        "surface_container_highest": mix(raised, raised2, 0.6),
        "surface_tint": pri,
        "outline": outline, "outline_variant": raised2,
        "inverse_surface": fg, "inverse_on_surface": base,
        "inverse_primary": mix(pri, black if dark else white, 0.35),
        "shadow": black, "scrim": black, "source_color": pri,
    })
    base16 = {
        "base00": base, "base01": deep, "base02": raised, "base03": outline,
        "base04": dim, "base05": fg, "base06": fg, "base07": fg,
        "base08": red, "base09": orange, "base0a": yellow, "base0b": green,
        "base0c": cyan, "base0d": blue, "base0e": magenta, "base0f": mix(orange, red, 0.5),
    }
    return roles, base16, mode


def listing():
    out = []
    for p in PALETTES:
        d = p["dark"]
        l = p.get("light")
        out.append({
            "id": p["id"], "name": p["name"], "desc": p["desc"], "hasLight": l is not None,
            "dark": {"bg": d["ladder"][2], "card": d["ladder"][3], "fg": d["fg"],
                     "swatch": [d["accents"][d["primary"]], d["accents"][d["secondary"]], d["accents"][d["tertiary"]]],
                     "accents": d["accents"], "primary": d["primary"]},
            "light": None if not l else {"bg": l["ladder"][2], "card": l["ladder"][3], "fg": l["fg"],
                                         "swatch": [l["accents"][l["primary"]], l["accents"][l["secondary"]], l["accents"][l["tertiary"]]],
                                         "accents": l["accents"], "primary": l["primary"]},
        })
    return out


if __name__ == "__main__":
    if len(sys.argv) >= 2 and sys.argv[1] == "list":
        print(json.dumps(listing()))
    elif len(sys.argv) >= 3 and sys.argv[1] == "show":
        r, b, m = build(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else "dark", sys.argv[4] if len(sys.argv) > 4 else "")
        print(json.dumps({"mode": m, "roles": r, "base16": b}, indent=1))
    else:
        sys.exit(__doc__)
