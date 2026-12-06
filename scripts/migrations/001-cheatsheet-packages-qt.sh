#!/usr/bin/env bash
# 1.2.0: Super+K keyboard shortcuts, Super+Shift+I install / remove apps,
# and Qt apps in NullRoot colours (QT_QPA_PLATFORMTHEME=qt6ct).
conf="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.lua"
[ -f "$conf" ] || exit 0
changed=0
cp -n "$conf" "$conf.bak-nullroot-1.2.0"
add_after_settings() {   # $1 = line to add, placed after the Settings bind (or at the end)
    if grep -q 'ipc call settings toggle' "$conf"; then
        python3 - "$conf" "$1" <<'PY'
import sys
p, line = sys.argv[1], sys.argv[2]
lines = open(p).read().split("\n")
i = max(i for i, l in enumerate(lines) if "ipc call settings toggle" in l)
lines.insert(i + 1, line)
open(p, "w").write("\n".join(lines))
PY
    else
        printf '%s\n' "$1" >> "$conf"
    fi
    changed=1
}
qs="qs -p $NR_DIR"
grep -q 'ipc call packages toggle' "$conf" || \
    add_after_settings "hl.bind(mainMod .. \" + SHIFT + I\", hl.dsp.exec_cmd(\"$qs ipc call packages toggle\"))  -- install / remove apps"
grep -q 'ipc call keybinds toggle' "$conf" || \
    add_after_settings "hl.bind(mainMod .. \" + K\", hl.dsp.exec_cmd(\"$qs ipc call keybinds toggle\"))  -- keyboard shortcuts"
grep -q 'QT_QPA_PLATFORMTHEME' "$conf" || { printf '\nhl.env("QT_QPA_PLATFORMTHEME", "qt6ct")   -- Qt apps take NullRoot colours\n' >> "$conf"; changed=1; }
[ "$changed" = 1 ] && command -v hyprctl >/dev/null && hyprctl reload >/dev/null 2>&1
exit 0
