#!/bin/sh
# Pending Arch updates as JSON lines: {"name","old","new","aur"}
# Uses a private copy of the package databases (like checkupdates), so it
# never touches the real ones and needs no password.
db="${XDG_CACHE_HOME:-$HOME/.cache}/nullroot/pacman-db"
mkdir -p "$db"
[ -e "$db/local" ] || ln -s /var/lib/pacman/local "$db/local"
if command -v checkupdates >/dev/null; then
    list=$(CHECKUPDATES_DB="$db" checkupdates 2>/dev/null)
else
    mkdir -p "$db/sync"
    # start from the system's copy so only changes download
    for f in /var/lib/pacman/sync/*.db; do [ -e "$db/sync/${f##*/}" ] || cp -p "$f" "$db/sync/" 2>/dev/null; done
    fakeroot -- pacman -Sy --disable-sandbox --dbpath "$db" --logfile /dev/null >/dev/null 2>&1
    list=$(pacman -Qu --dbpath "$db" 2>/dev/null)
fi
printf '%s\n' "$list" | awk 'NF>=4 && $3=="->" { printf "{\"name\":\"%s\",\"old\":\"%s\",\"new\":\"%s\",\"aur\":false}\n", $1, $2, $4 }'
for h in paru yay; do
    if command -v $h >/dev/null; then
        $h -Qua 2>/dev/null | grep -v '\[ignored\]' | awk 'NF>=4 && $3=="->" { printf "{\"name\":\"%s\",\"old\":\"%s\",\"new\":\"%s\",\"aur\":true}\n", $1, $2, $4 }'
        break
    fi
done
