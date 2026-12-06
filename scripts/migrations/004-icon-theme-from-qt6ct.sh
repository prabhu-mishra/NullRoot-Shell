#!/bin/sh
# NullRoot 1.18.0: the shell's icons follow the theme you pick in Settings →
# Icons & cursor (written to qt6ct) instead of being fixed to breeze-dark.
# If qt6ct has no icon theme yet, give it the one the shell used before, so
# nothing changes for you until you pick one.
set -e
for ct in qt6ct qt5ct; do
    conf="$HOME/.config/$ct/$ct.conf"
    grep -q '^icon_theme=.' "$conf" 2>/dev/null && continue
    theme=breeze-dark
    [ -d /usr/share/icons/breeze-dark ] || theme=Adwaita
    mkdir -p "$(dirname "$conf")"
    [ -f "$conf" ] && cp "$conf" "$conf.bak-nullroot-004"
    if grep -q '^\[Appearance\]' "$conf" 2>/dev/null; then
        sed -i "/^\[Appearance\]/a icon_theme=$theme" "$conf"
    else
        printf '[Appearance]\nicon_theme=%s\n' "$theme" >> "$conf"
    fi
done
