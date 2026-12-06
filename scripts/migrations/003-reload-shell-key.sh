#!/usr/bin/env bash
# NullRoot 1.8.0: Super + Ctrl + R reloads the shell. Added to your
# hyprland.lua once (a copy is kept as hyprland.lua.bak-nullroot-003), only if
# you haven't bound that key yourself.
set -u
dir="${NR_DIR:-$(cd "$(dirname "$0")/../.." && pwd)}"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.lua"
[ -f "$cfg" ] || exit 0
grep -q "ipc call shell reload" "$cfg" && exit 0
grep -qE "hl\.bind\([^,]*\"[^\"]*CTRL \+ R\"" "$cfg" && exit 0
cp "$cfg" "$cfg.bak-nullroot-003"
{
    echo
    echo "-- NullRoot 1.8.0 (scripts/migrations/003)"
    echo "hl.bind(\"SUPER + CTRL + R\", hl.dsp.exec_cmd(\"qs -p $dir ipc call shell reload\"))   -- reload the shell"
} >> "$cfg"
command -v hyprctl >/dev/null && hyprctl reload >/dev/null 2>&1
exit 0
