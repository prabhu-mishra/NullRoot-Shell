#!/usr/bin/env bash
# NullRoot language & region (the parts that need your password; run in a terminal).
#   region.sh timezone <Area/City>     set the system time zone
#   region.sh lang <xx_YY.UTF-8>       system language for apps (takes effect after logging in again)
#   region.sh status                   JSON: {timezone, ntp, lang}
set -u
case "${1:-}" in
    status)
        tz=$(timedatectl show -p Timezone --value 2>/dev/null)
        ntp=$(timedatectl show -p NTP --value 2>/dev/null)
        lang=$(localectl status 2>/dev/null | sed -n 's/.*LANG=\([^ ]*\).*/\1/p' | head -1)
        printf '{"timezone":"%s","ntp":%s,"lang":"%s"}\n' "$tz" "$([ "$ntp" = yes ] && echo true || echo false)" "${lang:-$LANG}" ;;
    timezone)
        [[ "${2:-}" =~ ^[A-Za-z_]+(/[A-Za-z0-9_+-]+)+$ ]] && [ -e "/usr/share/zoneinfo/$2" ] || { echo "unknown time zone: ${2:-}"; exit 1; }
        sudo timedatectl set-timezone "$2" && echo "Time zone is now $2" ;;
    lang)
        [[ "${2:-}" =~ ^[a-z]{2,3}_[A-Z]{2}\.UTF-8$ ]] || { echo "give something like hi_IN.UTF-8"; exit 1; }
        if ! locale -a 2>/dev/null | grep -qix "${2/UTF-8/utf8}"; then
            echo "Turning on $2 in /etc/locale.gen"
            sudo sed -i "s/^#\s*\(${2//./\\.} UTF-8\)/\1/" /etc/locale.gen
            grep -q "^${2//./\\.} UTF-8" /etc/locale.gen || echo "$2 UTF-8" | sudo tee -a /etc/locale.gen >/dev/null
            sudo locale-gen || exit 1
        fi
        sudo localectl set-locale "LANG=$2" && echo "Done. Log out and in again for apps to use it." ;;
    *) sed -n '2,5p' "$0" ;;
esac
