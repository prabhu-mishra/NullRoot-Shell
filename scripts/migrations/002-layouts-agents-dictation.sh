#!/usr/bin/env bash
# NullRoot 1.3.0: shortcuts for workspace layouts, minimize, the agents panel
# and drop-down console, dictation and multiple screens. Added to your
# hyprland.lua once (a copy is kept as hyprland.lua.bak-nullroot-002), only
# for keys you haven't bound yourself.
set -u
dir="${NR_DIR:-$(cd "$(dirname "$0")/../.." && pwd)}"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.lua"
[ -f "$cfg" ] || exit 0
grep -q "NullRoot 1.3.0 shortcuts" "$cfg" && exit 0
cp "$cfg" "$cfg.bak-nullroot-002"
q="qs -p $dir ipc call"
taken() { grep -qE "hl\.bind\([^,]*\"[^\"]*\+ $1\"" "$cfg"; }
{
    echo
    echo "-- NullRoot 1.3.0 shortcuts (scripts/migrations/002)"
    taken "SHIFT \+ L" || echo "hl.bind(\"SUPER + SHIFT + L\", hl.dsp.exec_cmd(\"$q layouts cycle\"))     -- workspace layout: tiling → scrolling → floating"
    taken "ALT \+ L"   || echo "hl.bind(\"SUPER + ALT + L\", hl.dsp.exec_cmd(\"$q layouts back\"))        -- workspace layout, the other way"
    taken "ALT \+ M"   || echo "hl.bind(\"SUPER + ALT + M\", hl.dsp.exec_cmd(\"$q windows minimize\"))   -- minimize the window"
    taken "SHIFT \+ ALT \+ M" || echo "hl.bind(\"SUPER + SHIFT + ALT + M\", hl.dsp.exec_cmd(\"$q windows restore\")) -- bring the last minimized back"
    taken "CTRL \+ X"  || echo "hl.bind(\"SUPER + CTRL + X\", hl.dsp.exec_cmd(\"$q agents toggle\"))      -- coding agents"
    taken "grave"      || echo "hl.bind(\"SUPER + grave\", hl.dsp.exec_cmd(\"$dir/scripts/dropdown.sh\"))  -- drop-down agent console"
    if ! taken "ALT \+ D"; then
        echo "hl.bind(\"SUPER + ALT + D\", hl.dsp.exec_cmd(\"$dir/scripts/dictate.sh start\"))                     -- dictation: hold and talk"
        echo "hl.bind(\"SUPER + ALT + D\", hl.dsp.exec_cmd(\"$dir/scripts/dictate.sh stop\"), { release = true })  -- … let go to type"
    fi
    taken "CTRL \+ comma"  || echo "hl.bind(\"SUPER + CTRL + comma\", hl.dsp.focus({ monitor = \"-1\" }))            -- focus the previous screen"
    taken "CTRL \+ period" || echo "hl.bind(\"SUPER + CTRL + period\", hl.dsp.focus({ monitor = \"+1\" }))           -- focus the next screen"
    taken "SHIFT \+ CTRL \+ comma"  || echo "hl.bind(\"SUPER + SHIFT + CTRL + comma\", hl.dsp.window.move({ monitor = \"-1\" }))  -- window to the previous screen"
    taken "SHIFT \+ CTRL \+ period" || echo "hl.bind(\"SUPER + SHIFT + CTRL + period\", hl.dsp.window.move({ monitor = \"+1\" })) -- window to the next screen"
    taken "ALT \+ period" || echo "hl.bind(\"SUPER + ALT + period\", hl.dsp.workspace.move({ monitor = \"+1\" }))   -- this workspace to the next screen"
} >> "$cfg"
command -v hyprctl >/dev/null && hyprctl reload >/dev/null 2>&1
exit 0
