#!/usr/bin/env bash
# NullRoot drop-down console (Super+`): your default AI agent in a terminal
# that slides down from the top. Press again to hide it; it keeps running.
#   dropdown.sh [toggle|restart]
dir=$(cd "$(dirname "$0")/.." && pwd)
class=nullroot-agent
running() { hyprctl clients -j | grep -q "\"class\": \"$class\""; }
if [ "${1:-toggle}" = restart ] && running; then
    hyprctl dispatch "hl.dsp.window.close({ window = \"class:$class\" })" >/dev/null; sleep 0.3
fi
if ! running; then
    agent=$(python3 -I "$dir/scripts/defaults.py" agent-cmd)
    cmd=${agent:-$SHELL}
    cd "$HOME" || exit
    if command -v kitty >/dev/null; then setsid kitty --class "$class" -e sh -c "$cmd; exec \$SHELL" >/dev/null 2>&1 &
    elif command -v foot >/dev/null; then setsid foot --app-id "$class" sh -c "$cmd; exec \$SHELL" >/dev/null 2>&1 &
    elif command -v alacritty >/dev/null; then setsid alacritty --class "$class" -e sh -c "$cmd; exec \$SHELL" >/dev/null 2>&1 &
    else echo "needs kitty, foot or alacritty"; exit 1
    fi
    exit 0      # the window rule puts it on special:agent and shows it
fi
hyprctl dispatch 'hl.dsp.workspace.toggle_special("agent")' >/dev/null
