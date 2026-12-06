#!/bin/sh
# Screenshots for NullRoot.
#   capture.sh shot region|window|screen [delay-seconds] [edit]
#   capture.sh area region|screen          print a geometry for recording
# Saves to $NR_SHOT_DIR (default ~/Pictures/Screenshots), copies it to the
# clipboard and shows a notification with Edit / Open.
mode=${2:-region}
shots=${NR_SHOT_DIR:-${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots}

monitor() { hyprctl monitors -j | python3 -c "import json,sys; print(next(m['name'] for m in json.load(sys.stdin) if m['focused']))"; }
# boxes of the windows you can see, for slurp to snap to
windows() {
    hyprctl clients -j | python3 -c "
import json,sys,subprocess
ws={m['activeWorkspace']['id'] for m in json.loads(subprocess.check_output(['hyprctl','monitors','-j']))}
for c in json.load(sys.stdin):
    if c['workspace']['id'] in ws and not c.get('hidden'):
        x,y=c['at']; w,h=c['size']; print(f'{x},{y} {w}x{h}')"
}
area() {
    case "$1" in
        region) slurp -d ;;
        window) windows | slurp -r ;;
        screen) echo "@$(monitor)" ;;
    esac
}

case "$1" in
area)
    area "$mode" ;;
shot)
    delay=${3:-0}; edit=$4
    sleep 0.35                       # let the shell's panel fade out
    g=$(area "$mode") || exit 1
    [ -n "$g" ] || exit 1
    [ "$delay" -gt 0 ] 2>/dev/null && sleep "$delay"
    mkdir -p "$shots"
    f="$shots/Screenshot_$(date +%Y-%m-%d_%H-%M-%S).png"
    case "$g" in
        @*) grim -o "${g#@}" "$f" ;;
        *) grim -g "$g" "$f" ;;
    esac || exit 1
    command -v wl-copy >/dev/null && wl-copy --type image/png < "$f"
    echo "$f"
    if [ -n "$edit" ] && command -v satty >/dev/null; then
        satty --filename "$f" --output-filename "$f" --copy-command wl-copy --early-exit &
        exit 0
    fi
    # NullRoot's own preview card; the notification below only if the shell isn't running
    nr_dir=$(cd "$(dirname "$0")/.." && pwd)
    if qs -p "$nr_dir" ipc call capture shown "$f" >/dev/null 2>&1; then exit 0; fi
    (
        acts="-A open=Open"
        command -v satty >/dev/null && acts="-A edit=Edit $acts"
        phone=$(kdeconnect-cli -a --id-only 2>/dev/null | head -1)
        [ -n "$phone" ] && acts="$acts -A phone=Phone"
        a=$(notify-send -a "Screenshot" -i "$f" $acts --wait "Screenshot saved" "Copied to clipboard · ${f##*/}")
        case "$a" in
            edit) satty --filename "$f" --output-filename "$f" --copy-command wl-copy --early-exit ;;
            open) xdg-open "$f" ;;
            phone) kdeconnect-cli -d "$phone" --share "$f" ;;
        esac
    ) >/dev/null 2>&1 &
    ;;
*)
    echo "usage: capture.sh shot region|window|screen [delay] [edit]" >&2; exit 1 ;;
esac
