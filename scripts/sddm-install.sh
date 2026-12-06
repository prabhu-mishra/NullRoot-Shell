#!/bin/sh
# NullRoot-Shell: install / remove the NullRoot login screen for SDDM. Run once
# with sudo (Settings → Lock screen → Login screen gives you the line):
#   sudo sh sddm-install.sh install <your user>
#   sudo sh sddm-install.sh remove
#
# The theme lives in /var/lib/nullroot-sddm/theme, owned by you, so NullRoot
# can keep its wallpaper, colours and options up to date without sudo. SDDM
# finds it through /usr/share/sddm/themes/nullroot (a link) and uses it
# because of /etc/sddm.conf.d/nullroot.conf. Nothing else is changed.
set -eu
DATA=/var/lib/nullroot-sddm
LINK=/usr/share/sddm/themes/nullroot
CONF=/etc/sddm.conf.d/nullroot.conf
HERE="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
SRC="$HERE/../system/sddm/nullroot"

[ "$(id -u)" = 0 ] || { echo "Run it with sudo"; exit 1; }
case "${1:-}" in
install)
    user="${2:-${SUDO_USER:-}}"
    id "$user" >/dev/null 2>&1 || { echo "Which user? sudo sh $0 install <user>"; exit 1; }
    [ -f "$SRC/Main.qml" ] || { echo "Theme files not found at $SRC"; exit 1; }
    mkdir -p "$DATA/theme"
    for f in Main.qml metadata.desktop theme.conf; do cp "$SRC/$f" "$DATA/theme/$f"; done
    chown -R "$user:" "$DATA"
    chmod 755 "$DATA" "$DATA/theme"
    chmod -R a+rX "$DATA/theme"
    mkdir -p /usr/share/sddm/themes
    [ -e "$LINK" ] && [ ! -L "$LINK" ] && { echo "$LINK exists and isn't ours; leaving it"; exit 1; }
    ln -sfn "$DATA/theme" "$LINK"
    mkdir -p /etc/sddm.conf.d
    printf '# NullRoot-Shell login screen (sddm-install.sh remove takes it away)\n[Theme]\nCurrent=nullroot\n' > "$CONF"
    echo "Done. NullRoot will fill in your wallpaper and colours now; you'll see it at the next login."
    ;;
remove)
    rm -f "$CONF"
    [ -L "$LINK" ] && rm -f "$LINK"
    rm -rf "$DATA"
    echo "Removed. SDDM is back to its default theme."
    ;;
*) echo "usage: sudo sh $0 install <user> | remove"; exit 1 ;;
esac
