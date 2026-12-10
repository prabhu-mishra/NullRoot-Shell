#!/usr/bin/env bash
# NullRoot-Shell installer: gets what the shell needs and adds NullRoot
# Settings to your apps. Safe to run again (only missing packages are added).
# Everything is done for you: packages, Hyprland, notifications, the
# terminal, and NullRoot starts right away if Hyprland is running.
#   ./install.sh                 colours and animation in a terminal
#   ./install.sh --no-terminal   leave your shell prompt (zsh/bash) alone
#   NO_COLOR=1 ./install.sh      plain text (also automatic when piped)
set -euo pipefail

DO_TERMINAL=1
for a in "$@"; do
    case $a in
        --no-terminal) DO_TERMINAL=0 ;;
        -h|--help) sed -n '2,/^set /p' "$0" | grep '^#' | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $a (try --help)"; exit 2 ;;
    esac
done

here="$(cd "$(dirname "$0")" && pwd)"
PKGS=(
    quickshell qt6-svg qt6-imageformats
    ttf-material-symbols-variable ttf-roboto noto-fonts-emoji kdeconnect sshfs
    adw-gtk-theme qt6ct dconf git
    networkmanager pipewire wireplumber upower
    matugen brightnessctl bluez bluez-utils libnotify python
    grim slurp ffmpeg qt6-multimedia-ffmpeg
    kitty wl-clipboard cliphist curl xdg-utils glib2
    cava satty wf-recorder qrencode playerctl
)
# the terminal setup's packages come in the same (single) pacman run
TERM_PKGS=(zsh starship zsh-autosuggestions zsh-syntax-highlighting zsh-completions
           fzf eza bat zoxide fastfetch ttf-jetbrains-mono-nerd)

# ── looks ──────────────────────────────────────────────────────────────
if [[ -t 1 && -z "${NO_COLOR:-}" && "${TERM:-dumb}" != dumb ]]; then
    FANCY=1
    R=$'\e[0m' B=$'\e[1m' D=$'\e[2m'
    PEACH=$'\e[38;2;255;182;139m' SAGE=$'\e[38;2;200;202;148m' RED=$'\e[38;2;255;137;137m'
    GREY=$'\e[38;2;160;150;145m'
else
    FANCY=0; R= B= D= PEACH= SAGE= RED= GREY=
fi
nap() { [[ $FANCY == 1 ]] && sleep "$1" || true; }

# text in a peach → sage gradient, one colour per letter
gradient() {
    local s=$1 n=${#1} i r g b
    [[ $FANCY == 1 ]] || { printf '%s' "$s"; return; }
    for ((i = 0; i < n; i++)); do
        r=$((255 + (200 - 255) * i / (n > 1 ? n - 1 : 1)))
        g=$((182 + (202 - 182) * i / (n > 1 ? n - 1 : 1)))
        b=$((139 + (148 - 139) * i / (n > 1 ? n - 1 : 1)))
        printf '\e[38;2;%d;%d;%dm%s' "$r" "$g" "$b" "${s:i:1}"
    done
    printf '%s' "$R"
}
# letters appear one by one
typeout() {
    local s=$1 i
    if [[ $FANCY == 1 ]]; then
        for ((i = 0; i < ${#s}; i++)); do printf '%s' "${s:i:1}"; sleep 0.012; done
    else printf '%s' "$s"; fi
    printf '\n'
}

banner() {
    # the logo: the root prompt "#" with its cursor "_", built line by line
    local logo=(
        "      ██   ██         "
        "   ███████████        "
        "     ██   ██          "
        "  ███████████         "
        "    ██   ██     ████  "
    )
    printf '\n'
    for l in "${logo[@]}"; do printf '   %s\n' "$(gradient "$l")"; nap 0.06; done
    printf '\n   %s  %s\n' "$(gradient "N U L L R O O T")" "${GREY}shell${R}"
    printf '   %s' "$D"; typeout "a desktop that's yours, in the colours of your wallpaper"; printf '%s\n' "$R"
}

# ── steps ──────────────────────────────────────────────────────────────
STEP=0 TOTAL=7
LOG=$(mktemp -t nullroot-install.XXXXXX)
trap 'rm -f "$LOG"; [[ $FANCY == 1 ]] && printf "\e[?25h"' EXIT

head_() { STEP=$((STEP + 1)); printf '\n %s%s %d/%d %s %s%s%s\n' "$PEACH" "$B" "$STEP" "$TOTAL" "$R" "$B" "$1" "$R"; }
ok()    { printf '   %s✓%s %s\n' "$SAGE" "$R" "$1"; }
warn()  { printf '   %s!%s %s\n' "$PEACH" "$R" "$1"; }
fail()  { printf '   %s✗ %s%s\n' "$RED" "$1" "$R"; }

# run a quiet command with a spinner; on failure show the end of its output
spin() {
    local msg=$1; shift
    if [[ $FANCY == 0 ]]; then
        printf '   … %s\n' "$msg"
        "$@" >"$LOG" 2>&1 || { fail "$msg"; tail -n 15 "$LOG"; exit 1; }
        ok "$msg"; return
    fi
    "$@" >"$LOG" 2>&1 &
    local pid=$! frames=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏) i=0
    printf '\e[?25l'
    while kill -0 "$pid" 2>/dev/null; do
        printf '\r   %s%s%s %s' "$PEACH" "${frames[i++ % 10]}" "$R" "$msg"
        sleep 0.08
    done
    printf '\e[?25h'
    if wait "$pid"; then printf '\r\e[K'; ok "$msg"
    else printf '\r\e[K'; fail "$msg"; tail -n 15 "$LOG" | sed 's/^/     /'; exit 1; fi
}

# ── go ─────────────────────────────────────────────────────────────────
[[ -n "${NR_MOVED:-}" ]] || banner
TARGET="$HOME/.config/quickshell/nullroot"     # where NullRoot lives once installed
HYPR="$HOME/.config/hypr/hyprland.lua"
CHANGED_HYPR=0

head_ "Checking your system"
if ! command -v pacman >/dev/null; then
    fail "pacman not found: NullRoot-Shell installs on Arch Linux (or an Arch-based distro)."
    exit 1
fi
ok "$(. /etc/os-release 2>/dev/null; echo "${PRETTY_NAME:-Arch Linux}")"
if command -v hyprctl >/dev/null; then
    hv=$(hyprctl version 2>/dev/null | grep -oE 'v?[0-9]+\.[0-9]+\.[0-9]+' | head -1 || true)
    ok "Hyprland ${hv:-installed}"
else
    warn "Hyprland isn't installed; adding it with the packages"
    PKGS+=(hyprland)
fi
# NullRoot lives in ~/.config/quickshell/nullroot (where Quickshell keeps
# shells), so the folder you cloned can go: it's moved there. A setup that
# already runs NullRoot from its own folder (an older install, or a copy you
# work on) stays where it is.
if [[ "$here" != "$TARGET" ]]; then
    if grep -qsF "$here" "$HYPR" || qs -p "$here" ipc show >/dev/null 2>&1; then
        ok "runs from ${here/#$HOME/\~} (your setup already uses it there)"
    elif [[ -e "$TARGET" ]]; then
        fail "${TARGET/#$HOME/\~} already exists and is a different copy."
        fail "Remove or rename it, then run this again."
        exit 1
    else
        mkdir -p "$(dirname "$TARGET")"
        mv "$here" "$TARGET"
        ok "moved ${here/#$HOME/\~} → ~/.config/quickshell/nullroot (you can forget the old folder)"
        NR_MOVED=1 exec "$TARGET/install.sh" "$@"
    fi
else
    ok "NullRoot in ~/.config/quickshell/nullroot"
fi
# how NullRoot is started and talked to from here on
if [[ "$here" == "$TARGET" ]]; then NR_QS="qs -c nullroot"; else NR_QS="qs -p $here"; fi
NR_LUA="$here/system/hyprland/nullroot.lua"
if [[ "$NR_LUA" == "$HOME"/* ]]; then
    LINE="dofile(os.getenv(\"HOME\") .. \"${NR_LUA#$HOME}\")"
else
    LINE="dofile(\"$NR_LUA\")"
fi
nap 0.15

head_ "Getting packages"
[[ $DO_TERMINAL == 1 ]] && PKGS+=("${TERM_PKGS[@]}")
mapfile -t missing < <(pacman -T "${PKGS[@]}" 2>/dev/null || true)
have=$(( ${#PKGS[@]} - ${#missing[@]} ))
ok "$have of ${#PKGS[@]} already installed"
if (( ${#missing[@]} )); then
    printf '   %sadding:%s %s\n' "$GREY" "$R" "${missing[*]}"
    printf '   %spacman asks for your password (sudo):%s\n\n' "$D" "$R"
    sudo pacman -S --needed --noconfirm "${missing[@]}"
    printf '\n'; ok "packages installed"
fi

# Bluetooth and Wi-Fi panels need their services running
if systemctl list-unit-files bluetooth.service >/dev/null 2>&1 && ! systemctl is-enabled -q bluetooth.service 2>/dev/null; then
    sudo systemctl enable --now bluetooth.service >/dev/null 2>&1 && ok "Bluetooth service turned on" || warn "couldn't turn on Bluetooth (sudo systemctl enable --now bluetooth)"
fi
if ! systemctl is-active -q NetworkManager.service 2>/dev/null; then
    warn "NetworkManager isn't running, so the Wi-Fi panel stays empty."
    warn "If you use it: sudo systemctl enable --now NetworkManager (turn off iwd / systemd-networkd first)"
fi

head_ "Fonts and icons"
spin "refreshing the font cache" fc-cache -f

head_ "Hooking into Hyprland"
mkdir -p "$(dirname "$HYPR")"
if [[ -f "$HYPR" ]] && grep -qF "system/hyprland/nullroot.lua" "$HYPR"; then
    ok "already set up"
elif [[ -f "$HYPR" ]] && grep -q "NullRoot-Shell" "$HYPR"; then
    ok "your hyprland.lua already starts NullRoot (set up by hand); left as it is"
elif [[ ! -f "$HYPR" && -f "${HYPR%.lua}.conf" ]]; then
    warn "you have the older hyprland.conf; NullRoot needs the Lua config (Hyprland 0.55+)."
    warn "make a hyprland.lua, then run this again. Your hyprland.conf wasn't touched."
else
    if [[ ! -f "$HYPR" ]]; then
        if [[ -f /usr/share/hypr/hyprland.lua ]]; then
            cp /usr/share/hypr/hyprland.lua "$HYPR"; ok "started from Hyprland's default config"
        else
            : >"$HYPR"
        fi
    else
        bak="$HYPR.bak-nullroot-$(date +%Y%m%d-%H%M%S)"
        cp "$HYPR" "$bak"; ok "backup: ${bak/#$HOME/\~}"
    fi
    { printf -- '-- NullRoot-Shell (added by install.sh). Delete this line to turn NullRoot off.\n%s\n\n' "$LINE"; cat "$HYPR"; } >"$HYPR.nr-new"
    mv "$HYPR.nr-new" "$HYPR"
    CHANGED_HYPR=1
    ok "added one line to the top of ~/.config/hypr/hyprland.lua"
    ok "NullRoot's keys come first; your other keys and settings stay"
fi

head_ "Notifications"
stopped=()
for svc in dunst mako swaync fnott; do
    if systemctl --user cat "$svc.service" >/dev/null 2>&1 \
        && [[ "$(systemctl --user is-enabled "$svc.service" 2>/dev/null)" != masked ]]; then
        systemctl --user mask --now "$svc.service" >/dev/null 2>&1 && stopped+=("$svc")
    fi
    pkill -x "$svc" 2>/dev/null && [[ " ${stopped[*]} " != *" $svc "* ]] && stopped+=("$svc") || true
done
if (( ${#stopped[@]} )); then ok "stopped ${stopped[*]} (NullRoot shows notifications itself)"
else ok "no other notification app running"; fi

head_ "Terminal"
if [[ $DO_TERMINAL == 1 ]]; then
    if grep -qsF "$here/terminal/" ~/.zshrc ~/.bashrc; then
        ok "already set up"
    else
        printf '   %sprompt, colours and a fastfetch greeting for zsh and bash%s\n\n' "$D" "$R"
        NR_YES=1 "$here/terminal/setup.sh"
        printf '\n'; ok "terminal set up (new terminals show it)"
    fi
else
    ok "skipped (--no-terminal)"
fi

head_ "Starting NullRoot"
mkdir -p ~/.local/share/applications
sed "s|@NR_QS@|$NR_QS|" "$here/system/applications/nullroot-settings.desktop" >~/.local/share/applications/nullroot-settings.desktop
command -v update-desktop-database >/dev/null && update-desktop-database -q ~/.local/share/applications 2>/dev/null || true
ok "NullRoot Settings added to your apps"
"$here/scripts/apps-setup.sh" && ok "AppImages: double-click one to add it, updates are looked for"
STARTED=0
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    if [[ $CHANGED_HYPR == 1 ]]; then
        hyprctl reload >/dev/null 2>&1 && ok "Hyprland reloaded with NullRoot's keys"
    fi
    if $NR_QS ipc show >/dev/null 2>&1; then
        ok "NullRoot is already running"
    else
        setsid -f $NR_QS >/dev/null 2>&1
        spin "starting the shell" sh -c "for i in \$(seq 40); do $NR_QS ipc show >/dev/null 2>&1 && exit 0; sleep 0.25; done; exit 1"
        STARTED=1
    fi
else
    ok "it starts the next time you log in to Hyprland"
fi

# ── done ───────────────────────────────────────────────────────────────
nap 0.2
w=60
line() { printf '   %s│%s %-*s %s│%s\n' "$GREY" "$R" $((w - 4)) "$1" "$GREY" "$R"; }
printf '\n   %s╭%s╮%s\n' "$GREY" "$(printf '─%.0s' $(seq 1 $((w - 2))))" "$R"
printf '   %s│%s %s%-*s%s %s│%s\n' "$GREY" "$R" "$B" $((w - 4)) "All set." "$R" "$GREY" "$R"
line ""
if [[ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    line "Log in to Hyprland and NullRoot starts with it."
    line ""
fi
line "SUPER + A    open an app"
line "SUPER + I    Settings (themes, wallpaper, widgets)"
line "SUPER + K    every shortcut"
line "SUPER + M    say hi to Momo"
printf '   %s╰%s╯%s\n\n' "$GREY" "$(printf '─%.0s' $(seq 1 $((w - 2))))" "$R"
printf '   %s\n\n' "$(gradient "Enjoy your shell  #_")"
