#!/bin/sh
# KDE Connect helper for NullRoot (MIT).
#   phones.sh list           one line per known device, tab separated:
#                            id  name  state  type  battery(-1 = unknown)  charging(true|false)
#                            prints "none" when KDE Connect isn't installed
#   phones.sh browse <id>    mount the device's storage and open it in the file manager
#   phones.sh pick           system file chooser (xdg portal), prints the chosen paths
dbus_get() {
    gdbus call --session --dest org.kde.kdeconnect --object-path "$1" \
        --method org.freedesktop.DBus.Properties.Get "$2" "$3" 2>/dev/null |
        sed "s/^(<\(.*\)>,)$/\1/; s/^'//; s/'$//"
}
case "$1" in
list)
    command -v kdeconnect-cli >/dev/null || { echo none; exit 0; }
    kdeconnect-cli -l 2>/dev/null | sed -n 's/^- \(.*\): \([0-9a-zA-Z_-]*\)\( .*\)\{0,1\} (\([^()]*\))$/\2\t\1\t\4/p' |
    while IFS="$(printf '\t')" read -r id name st; do
        p=/modules/kdeconnect/devices/$id
        type=$(dbus_get "$p" org.kde.kdeconnect.device type)
        ch=$(dbus_get "$p/battery" org.kde.kdeconnect.device.battery charge)
        chg=$(dbus_get "$p/battery" org.kde.kdeconnect.device.battery isCharging)
        printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$id" "$name" "$st" "${type:-phone}" "${ch:--1}" "${chg:-false}"
    done ;;
browse)
    p=/modules/kdeconnect/devices/$2/sftp
    gdbus call --session --dest org.kde.kdeconnect --object-path "$p" \
        --method org.kde.kdeconnect.device.sftp.mountAndWait >/dev/null 2>&1
    dir=$(gdbus call --session --dest org.kde.kdeconnect --object-path "$p" \
        --method org.kde.kdeconnect.device.sftp.getMountPoint 2>/dev/null | sed "s/^('\(.*\)',)$/\1/")
    [ -d "$dir" ] || { notify-send -a "Phones" "Couldn't open the phone's files" "Allow storage access in the KDE Connect app, and install sshfs."; exit 1; }
    exec "$(dirname "$0")/nr-open" files "$dir" ;;
pick|pickdir)
    # pickdir: one folder (Settings → Accounts uses it too)
    if [ "$1" = pickdir ]; then opts="'directory': <true>"; else opts="'multiple': <true>"; fi
    tmp=$(mktemp); tok="nr$$"
    gdbus monitor --session --dest org.freedesktop.portal.Desktop >"$tmp" 2>/dev/null & mon=$!
    sleep 0.2
    h=$(gdbus call --session --dest org.freedesktop.portal.Desktop --object-path /org/freedesktop/portal/desktop \
        --method org.freedesktop.portal.FileChooser.OpenFile "" "${2:-Send to phone}" \
        "{$opts, 'handle_token': <'$tok'>}" | sed "s/^(objectpath '\(.*\)',)$/\1/")
    for _ in $(seq 1 1200); do grep -q "^$h: org.freedesktop.portal.Request.Response" "$tmp" && break; sleep 0.25; done
    kill $mon 2>/dev/null
    grep "^$h: org.freedesktop.portal.Request.Response" "$tmp" | grep -o "file://[^']*" |
        python3 -c "import sys,urllib.parse;[print(urllib.parse.unquote(l.strip()[7:])) for l in sys.stdin]"
    rm -f "$tmp" ;;
*) echo "usage: phones.sh list|browse <id>|pick|pickdir" >&2; exit 1 ;;
esac
