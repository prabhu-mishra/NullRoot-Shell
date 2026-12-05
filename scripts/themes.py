#!/usr/bin/env python3
"""NullRoot theme wallpapers, drawn from code (original art: no logos,
characters or artwork from any game or brand).

usage: themes.py <out-dir> [id ...]    writes <out-dir>/<id>.png (2560x1440)
Needs rsvg-convert. Existing files are kept unless --force is given.
"""
import math
import os
import random
import subprocess
import sys

W, H = 2560, 1440


def svg(body, defs=""):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
            f'<defs>{defs}</defs>{body}</svg>')


def lin(id_, stops, x2=0, y2=1):
    s = "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)
    return f'<linearGradient id="{id_}" x1="0" y1="0" x2="{x2}" y2="{y2}">{s}</linearGradient>'


def rad(id_, stops, cx=0.5, cy=0.5, r=0.5):
    s = "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)
    return f'<radialGradient id="{id_}" cx="{cx}" cy="{cy}" r="{r}">{s}</radialGradient>'


def ridge(rnd, base, amp, step, color, opacity=1.0):
    """A hill line across the screen, filled down to the bottom."""
    pts, x = [], -50
    y = base
    while x <= W + 100:
        y = base + math.sin(x / 380 + rnd.random()) * amp * 0.6 + rnd.uniform(-amp, amp) * 0.4
        pts.append(f"{x:.0f},{y:.0f}")
        x += step
    return f'<polygon points="-50,{H} {" ".join(pts)} {W + 100},{H}" fill="{color}" opacity="{opacity}"/>'


# ── Battleground: drop at dusk over the hills ──────────────────────────────
def battleground():
    rnd = random.Random(7)
    defs = (lin("sky", [(0, "#151a2e", 1), (0.45, "#3b2a3a", 1), (0.75, "#c8643a", 1), (1, "#f0a24a", 1)])
            + rad("sun", [(0, "#ffd27a", 0.9), (0.4, "#ff9a4a", 0.35), (1, "#ff9a4a", 0)])
            + lin("smoke", [(0, "#e0463a", 0), (0.3, "#e0463a", 0.55), (1, "#ff8a6a", 0)], 0, 1))
    b = f'<rect width="{W}" height="{H}" fill="url(#sky)"/>'
    b += f'<circle cx="1820" cy="1010" r="420" fill="url(#sun)"/><circle cx="1820" cy="1010" r="110" fill="#ffcf7a" opacity="0.85"/>'
    # stars
    for _ in range(90):
        b += f'<circle cx="{rnd.uniform(0, W):.0f}" cy="{rnd.uniform(0, 500):.0f}" r="{rnd.uniform(0.8, 2.2):.1f}" fill="#fff" opacity="{rnd.uniform(0.2, 0.7):.2f}"/>'
    # plane + contrail
    b += '<path d="M -40 330 Q 900 250 1500 300" stroke="#fff" stroke-opacity="0.25" stroke-width="5" fill="none"/>'
    b += ('<g transform="translate(1500,300) rotate(4)" fill="#1a1622">'
          '<rect x="-90" y="-11" width="190" height="22" rx="11"/>'
          '<path d="M-10 -8 L-60 -95 L-30 -95 L40 -8 Z"/><path d="M-10 8 L-60 95 L-30 95 L40 8 Z"/>'
          '<path d="M-80 -6 L-110 -50 L-95 -50 L-60 -6 Z"/></g>')
    # parachutes
    for x, y, s in [(560, 430, 1.0), (820, 560, 0.7), (1180, 470, 0.85), (380, 640, 0.55), (1010, 720, 0.5)]:
        b += (f'<g transform="translate({x},{y}) scale({s})" opacity="0.92">'
              '<path d="M-90 0 Q-90 -95 0 -100 Q90 -95 90 0 Q75 -12 60 0 Q45 -12 30 0 Q15 -12 0 0 Q-15 -12 -30 0 Q-45 -12 -60 0 Q-75 -12 -90 0 Z" fill="#e8e2d0"/>'
              '<path d="M-30 -100 Q-30 -40 -30 0 M30 -100 Q30 -40 30 0" stroke="#c9b98a" stroke-width="6" fill="none"/>'
              '<path d="M-90 0 L-8 120 M90 0 L8 120 M-30 0 L-4 120 M30 0 L4 120" stroke="#2a2430" stroke-width="2"/>'
              '<rect x="-14" y="118" width="28" height="44" rx="10" fill="#2a2430"/></g>')
    # hills
    b += ridge(rnd, 1030, 60, 60, "#4a3040", 0.85)
    b += ridge(rnd, 1130, 50, 50, "#2e2230")
    # supply crate with smoke
    b += '<path d="M 640 1120 C 600 950 700 860 660 700 C 640 610 720 560 700 470" stroke="url(#smoke)" stroke-width="90" fill="none" stroke-linecap="round" opacity="0.8"/>'
    b += ('<g transform="translate(600,1090)"><rect width="110" height="80" rx="6" fill="#6b7a3a" stroke="#3d4620" stroke-width="6"/>'
          '<path d="M6 6 L104 74 M104 6 L6 74" stroke="#3d4620" stroke-width="6"/><rect x="38" y="30" width="34" height="20" rx="3" fill="#e8e2d0"/></g>')
    b += ridge(rnd, 1250, 40, 40, "#1a1520")
    # trees on the near ridge
    for _ in range(26):
        x, h = rnd.uniform(0, W), rnd.uniform(60, 130)
        y = 1250 + rnd.uniform(-20, 20)
        b += f'<path d="M{x:.0f} {y - h:.0f} L{x - h * 0.28:.0f} {y + 10:.0f} L{x + h * 0.28:.0f} {y + 10:.0f} Z" fill="#141018"/>'
    return svg(b, defs)


# ── Tactical: radar and crosshair on a steel map ───────────────────────────
def tactical():
    rnd = random.Random(3)
    defs = (lin("bg", [(0, "#1b2129", 1), (1, "#0e1217", 1)], 1, 1)
            + rad("glow", [(0, "#5b8fd6", 0.22), (1, "#5b8fd6", 0)])
            + '<linearGradient id="sweep" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#e2a23b" stop-opacity="0"/><stop offset="1" stop-color="#e2a23b" stop-opacity="0.35"/></linearGradient>'
            + '<pattern id="grid" width="80" height="80" patternUnits="userSpaceOnUse"><path d="M80 0 L0 0 0 80" fill="none" stroke="#9fb3c8" stroke-opacity="0.07" stroke-width="2"/></pattern>')
    b = f'<rect width="{W}" height="{H}" fill="url(#bg)"/><rect width="{W}" height="{H}" fill="url(#grid)"/>'
    # map blocks (buildings from above)
    for _ in range(38):
        x, y = rnd.randrange(0, W, 80), rnd.randrange(0, H, 80)
        w, h = rnd.choice([160, 240, 320]), rnd.choice([160, 240])
        b += f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#9fb3c8" fill-opacity="0.045" stroke="#9fb3c8" stroke-opacity="0.12" stroke-width="2"/>'
    # site callouts
    for (x, y, t) in [(640, 380, "A"), (2020, 1060, "B"), (1380, 260, "MID")]:
        b += f'<text x="{x}" y="{y}" font-family="Roboto Condensed" font-weight="700" font-size="64" fill="#e2a23b" fill-opacity="0.55" text-anchor="middle">{t}</text>'
        b += f'<circle cx="{x}" cy="{y - 20}" r="90" fill="none" stroke="#e2a23b" stroke-opacity="0.3" stroke-width="3" stroke-dasharray="14 10"/>'
    # radar
    cx, cy = 1700, 640
    b += f'<circle cx="{cx}" cy="{cy}" r="520" fill="url(#glow)"/>'
    for r in (130, 260, 390):
        b += f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="#5b8fd6" stroke-opacity="0.35" stroke-width="2"/>'
    b += f'<path d="M{cx} {cy} L{cx + 390} {cy} A390 390 0 0 0 {cx + 390 * math.cos(-0.6):.0f} {cy + 390 * math.sin(-0.6):.0f} Z" fill="url(#sweep)"/>'
    for _ in range(7):
        a, r = rnd.uniform(0, 6.28), rnd.uniform(60, 380)
        col = rnd.choice(["#5b8fd6", "#e2a23b"])
        b += f'<circle cx="{cx + r * math.cos(a):.0f}" cy="{cy + r * math.sin(a):.0f}" r="9" fill="{col}"/>'
    # crosshair
    x, y = 900, 760
    b += f'<g stroke="#7ee08a" stroke-width="6" stroke-linecap="round" opacity="0.9"><path d="M{x - 70} {y} H{x - 22} M{x + 22} {y} H{x + 70} M{x} {y - 70} V{y - 22} M{x} {y + 22} V{y + 70}"/></g><circle cx="{x}" cy="{y}" r="4" fill="#7ee08a"/>'
    # team bars
    b += f'<rect x="0" y="{H - 14}" width="{W / 2}" height="14" fill="#5b8fd6" opacity="0.8"/><rect x="{W / 2}" y="{H - 14}" width="{W / 2}" height="14" fill="#e2a23b" opacity="0.8"/>'
    return svg(b, defs)


# ── Fortress: a bright fantasy keep on green hills ─────────────────────────
def fortress():
    rnd = random.Random(11)
    defs = (lin("sky", [(0, "#4aa3e8", 1), (1, "#bfe6ff", 1)])
            + lin("stone", [(0, "#b9b2a6", 1), (1, "#8d867b", 1)])
            + rad("sunr", [(0, "#fff3b0", 1), (0.5, "#ffd54a", 0.5), (1, "#ffd54a", 0)])
            + lin("elixir", [(0, "#e86df2", 1), (1, "#8b2fc9", 1)]))
    b = f'<rect width="{W}" height="{H}" fill="url(#sky)"/>'
    b += '<circle cx="2140" cy="260" r="300" fill="url(#sunr)"/><circle cx="2140" cy="260" r="95" fill="#ffe27a"/>'
    for x, y, s in [(420, 230, 1.2), (1250, 160, 0.9), (1700, 330, 0.7)]:
        b += (f'<g transform="translate({x},{y}) scale({s})" fill="#fff" opacity="0.92">'
              '<circle cx="0" cy="0" r="70"/><circle cx="80" cy="-25" r="90"/><circle cx="175" cy="5" r="65"/><rect x="0" y="0" width="175" height="65"/></g>')
    b += ridge(rnd, 980, 50, 90, "#6cc24a")
    b += ridge(rnd, 1120, 40, 80, "#4fa83a")
    # keep
    cx, base = 1280, 1080
    b += f'<rect x="{cx - 330}" y="{base - 300}" width="660" height="300" fill="url(#stone)"/>'
    for i in range(12):  # battlements
        b += f'<rect x="{cx - 330 + i * 57}" y="{base - 340}" width="36" height="44" fill="url(#stone)"/>'
    for tx in (cx - 380, cx + 300):
        b += f'<rect x="{tx}" y="{base - 470}" width="110" height="470" fill="url(#stone)"/>'
        b += f'<path d="M{tx - 20} {base - 470} L{tx + 55} {base - 610} L{tx + 130} {base - 470} Z" fill="#c0392b"/>'
        b += f'<path d="M{tx + 55} {base - 610} V{base - 690}" stroke="#5a3a1a" stroke-width="6"/><path d="M{tx + 58} {base - 690} L{tx + 130} {base - 668} L{tx + 58} {base - 646} Z" fill="#ffd54a"/>'
    b += f'<rect x="{cx - 70}" y="{base - 590}" width="140" height="300" fill="url(#stone)"/><path d="M{cx - 95} {base - 590} L{cx} {base - 760} L{cx + 95} {base - 590} Z" fill="#2f5fb3"/>'
    b += f'<path d="M{cx - 80} {base} V{base - 120} A80 80 0 0 1 {cx + 80} {base - 120} V{base} Z" fill="#5a3a1a"/>'
    for i in range(0, 640, 64):  # stone lines
        b += f'<path d="M{cx - 330} {base - 300 + i % 300} H{cx + 330}" stroke="#7a746a" stroke-opacity="0.35" stroke-width="3"/>'
    # gold coins + elixir drops
    for _ in range(14):
        x, y = rnd.uniform(200, W - 200), rnd.uniform(1180, 1400)
        b += f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="26" ry="20" fill="#ffc83a" stroke="#c98a10" stroke-width="5"/>'
    for x, y in [(380, 1250), (2200, 1210), (1900, 1330)]:
        b += f'<path d="M{x} {y - 90} C{x + 60} {y - 20} {x + 55} {y + 40} {x} {y + 40} C{x - 55} {y + 40} {x - 60} {y - 20} {x} {y - 90} Z" fill="url(#elixir)" stroke="#5a1a80" stroke-width="5"/>'
    return svg(b, defs)


# ── Clay: a warm terminal ──────────────────────────────────────────────────
def clay():
    rnd = random.Random(5)
    defs = (rad("warm", [(0, "#d97757", 0.28), (1, "#d97757", 0)], 0.3, 0.35, 0.7)
            + '<pattern id="dots" width="40" height="40" patternUnits="userSpaceOnUse"><circle cx="2" cy="2" r="2" fill="#e8ddd2" fill-opacity="0.08"/></pattern>')
    b = f'<rect width="{W}" height="{H}" fill="#1c1a18"/><rect width="{W}" height="{H}" fill="url(#warm)"/><rect width="{W}" height="{H}" fill="url(#dots)"/>'
    x, y, w, h = 560, 330, 1440, 780
    b += f'<rect x="{x + 18}" y="{y + 26}" width="{w}" height="{h}" rx="36" fill="#000" opacity="0.35"/>'
    b += f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="36" fill="#262320" stroke="#3a3531" stroke-width="3"/>'
    for i, c in enumerate(("#d97757", "#c9a26b", "#8a9a6a")):
        b += f'<circle cx="{x + 50 + i * 40}" cy="{y + 46}" r="12" fill="{c}"/>'
    b += f'<path d="M{x} {y + 92} H{x + w}" stroke="#3a3531" stroke-width="3"/>'
    rows = [(0, "#d97757", "&gt;", "#e8ddd2", " fix the login bug"),
            (40, "#8a8178", "reading project files...", "", ""),
            (40, "#8a8178", "planning changes", "", ""),
            (40, "#c9a26b", "✓", "#e8ddd2", " updated 3 files"),
            (0, "", "", "", ""),
            (0, "#d97757", "&gt;", "", "")]
    ty = y + 180
    for dx, c1, t1, c2, t2 in rows:
        b += (f'<text x="{x + 70 + dx}" y="{ty}" font-family="JetBrainsMono Nerd Font" font-size="44" xml:space="preserve">'
              f'<tspan fill="{c1}">{t1}</tspan><tspan fill="{c2 or c1}">{t2}</tspan></text>')
        ty += 82
    b += f'<rect x="{x + 135}" y="{ty - 82 - 40}" width="26" height="50" fill="#d97757"/>'
    # loose code bars
    for _ in range(9):
        bx, by = rnd.choice([rnd.uniform(80, 420), rnd.uniform(2100, 2440)]), rnd.uniform(200, 1300)
        b += f'<rect x="{bx:.0f}" y="{by:.0f}" width="{rnd.uniform(60, 200):.0f}" height="14" rx="7" fill="#d97757" opacity="{rnd.uniform(0.15, 0.4):.2f}"/>'
    return svg(b, defs)


# ── Cyber: hex grid, falling bits and a shield ─────────────────────────────
def cyber():
    rnd = random.Random(9)
    defs = (rad("core", [(0, "#3ddc84", 0.25), (1, "#3ddc84", 0)])
            + lin("fade", [(0, "#3ddc84", 0.9), (1, "#3ddc84", 0)]))
    b = f'<rect width="{W}" height="{H}" fill="#05080a"/>'
    # hex grid
    r = 46
    for row in range(0, int(H / (r * 1.5)) + 2):
        for col in range(0, int(W / (r * 1.732)) + 2):
            cx = col * r * 1.732 + (row % 2) * r * 0.866
            cy = row * r * 1.5
            d = math.hypot(cx - 1280, cy - 720)
            op = max(0.03, 0.22 - d / 6000) if rnd.random() > 0.08 else 0.5
            pts = " ".join(f"{cx + r * 0.92 * math.cos(math.radians(60 * k + 30)):.0f},{cy + r * 0.92 * math.sin(math.radians(60 * k + 30)):.0f}" for k in range(6))
            b += f'<polygon points="{pts}" fill="none" stroke="#3ddc84" stroke-opacity="{op:.2f}" stroke-width="2"/>'
    # falling bits
    for _ in range(46):
        x = rnd.uniform(0, W)
        y0 = rnd.uniform(-200, H)
        n = rnd.randint(6, 16)
        for k in range(n):
            op = (k + 1) / n * 0.6
            b += f'<text x="{x:.0f}" y="{y0 + k * 34:.0f}" font-family="JetBrainsMono Nerd Font" font-size="28" fill="#3ddc84" fill-opacity="{op:.2f}">{rnd.choice("01")}</text>'
    # circuit traces
    for _ in range(14):
        x, y = rnd.uniform(0, W), rnd.uniform(0, H)
        d = f"M{x:.0f} {y:.0f}"
        for _ in range(4):
            if rnd.random() < 0.5: x += rnd.choice([-1, 1]) * rnd.uniform(80, 260)
            else: y += rnd.choice([-1, 1]) * rnd.uniform(80, 200)
            d += f" L{x:.0f} {y:.0f}"
        b += f'<path d="{d}" stroke="#2ad1c9" stroke-opacity="0.35" stroke-width="3" fill="none"/><circle cx="{x:.0f}" cy="{y:.0f}" r="7" fill="#2ad1c9" opacity="0.6"/>'
    # shield + lock
    b += '<circle cx="1280" cy="720" r="460" fill="url(#core)"/>'
    b += '<path d="M1280 430 L1500 510 V720 C1500 870 1400 960 1280 1010 C1160 960 1060 870 1060 720 V510 Z" fill="#071410" stroke="#3ddc84" stroke-width="10"/>'
    b += '<rect x="1210" y="700" width="140" height="120" rx="18" fill="#3ddc84"/><path d="M1235 700 V650 A45 45 0 0 1 1325 650 V700" fill="none" stroke="#3ddc84" stroke-width="20"/>'
    b += '<circle cx="1280" cy="750" r="15" fill="#071410"/><rect x="1272" y="755" width="16" height="36" fill="#071410"/>'
    return svg(b, defs)


# ── Developer: braces, branches and a code minimap ─────────────────────────
def developer():
    rnd = random.Random(2)
    defs = (lin("bg", [(0, "#1a1b2e", 1), (1, "#11121f", 1)], 1, 1)
            + rad("g1", [(0, "#7aa2f7", 0.22), (1, "#7aa2f7", 0)])
            + rad("g2", [(0, "#bb9af7", 0.2), (1, "#bb9af7", 0)]))
    b = f'<rect width="{W}" height="{H}" fill="url(#bg)"/>'
    b += '<circle cx="700" cy="520" r="700" fill="url(#g1)"/><circle cx="1950" cy="1000" r="650" fill="url(#g2)"/>'
    b += ('<text x="1280" y="900" font-family="JetBrainsMono Nerd Font" font-weight="700" font-size="620" text-anchor="middle" '
          'fill="#7aa2f7" fill-opacity="0.13">{ }</text>')
    # code minimap
    palette = ["#7aa2f7", "#bb9af7", "#9ece6a", "#e0af68", "#7dcfff", "#c0caf5"]
    y = 160
    while y < 1300:
        x = 160 + rnd.choice([0, 0, 40, 80, 120])
        for _ in range(rnd.randint(1, 4)):
            w = rnd.uniform(40, 220)
            b += f'<rect x="{x:.0f}" y="{y}" width="{w:.0f}" height="16" rx="8" fill="{rnd.choice(palette)}" opacity="0.55"/>'
            x += w + 18
        y += rnd.choice([34, 34, 34, 68])
    # git graph
    gx, colors = 2150, ["#7aa2f7", "#bb9af7", "#9ece6a"]
    b += f'<path d="M{gx} 120 V1320" stroke="{colors[0]}" stroke-width="10"/>'
    b += f'<path d="M{gx} 360 C{gx + 160} 380 {gx + 160} 420 {gx + 160} 520 V860 C{gx + 160} 940 {gx} 940 {gx} 1000" stroke="{colors[1]}" stroke-width="10" fill="none"/>'
    b += f'<path d="M{gx + 160} 600 C{gx + 300} 620 {gx + 300} 660 {gx + 300} 740 V780 C{gx + 300} 830 {gx + 160} 820 {gx + 160} 840" stroke="{colors[2]}" stroke-width="10" fill="none"/>'
    for yy in (200, 360, 520, 1000, 1160, 1300):
        b += f'<circle cx="{gx}" cy="{yy}" r="22" fill="#11121f" stroke="{colors[0]}" stroke-width="8"/>'
    for yy in (520, 680, 840):
        b += f'<circle cx="{gx + 160}" cy="{yy}" r="22" fill="#11121f" stroke="{colors[1]}" stroke-width="8"/>'
    b += f'<circle cx="{gx + 300}" cy="740" r="22" fill="#11121f" stroke="{colors[2]}" stroke-width="8"/>'
    b += '<text x="160" y="1380" font-family="JetBrainsMono Nerd Font" font-size="40" fill="#565f89">~/projects $ <tspan fill="#9ece6a">git commit -m "ship it"</tspan></text>'
    return svg(b, defs)


THEMES = {f.__name__: f for f in (battleground, tactical, fortress, clay, cyber, developer)}


def main():
    args = [a for a in sys.argv[1:] if a != "--force"]
    force = "--force" in sys.argv
    if not args:
        sys.exit(__doc__)
    out, ids = args[0], args[1:] or list(THEMES)
    os.makedirs(out, exist_ok=True)
    for i in ids:
        if i not in THEMES:
            print("unknown theme", i, file=sys.stderr); continue
        png = os.path.join(out, i + ".png")
        if os.path.exists(png) and not force:
            print(png); continue
        subprocess.run(["rsvg-convert", "-o", png], input=THEMES[i]().encode(), check=True)
        print(png, flush=True)


if __name__ == "__main__":
    main()
