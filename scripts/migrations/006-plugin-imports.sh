#!/usr/bin/env bash
# 1.29.2: since 1.16.0 the settings and control centre parts live under modules/,
# but the plugin template (and so most plugins) still imported them from their
# old place, so a plugin's Settings page or control centre tile didn't load.
# Point installed plugins at the new place. Changed files get a .bak-nullroot-006.
dir="${XDG_CONFIG_HOME:-$HOME/.config}/nullroot/plugins"
[ -d "$dir" ] || exit 0
find "$dir" -name '*.qml' -type f | while IFS= read -r f; do
    grep -qE '^import qs\.(settings\.parts|cc)[[:space:]]*$' "$f" || continue
    cp -p "$f" "$f.bak-nullroot-006"
    sed -i -E 's/^import qs\.settings\.parts[[:space:]]*$/import qs.modules.settings.parts/; s/^import qs\.cc[[:space:]]*$/import qs.modules.controlcenter/' "$f"
done
exit 0
