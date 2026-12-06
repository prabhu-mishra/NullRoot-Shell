#!/usr/bin/env bash
# NullRoot dictation: hold a key, talk, let go, and the words are typed where
# you are. Runs on this computer (whisper.cpp); nothing is sent anywhere.
#
#   dictate.sh start | stop | toggle    (Super+Alt+D held: start on press, stop on release)
#   dictate.sh status                   JSON: {ready, whisper, model, recording}
#   dictate.sh setup                    one-time: whisper-cpp + a speech model (run in a terminal)
set -u
dir=$(cd "$(dirname "$0")/.." && pwd)
data="${XDG_DATA_HOME:-$HOME/.local/share}/nullroot/whisper"
model="$data/ggml-${NR_WHISPER_MODEL:-base}.bin"
run="${XDG_RUNTIME_DIR:-/tmp}/nullroot-dictate"
mkdir -p "$run"
wav="$run/rec.wav"; pidf="$run/rec.pid"
ui() { qs -p "$dir" ipc call dictation state "$1" >/dev/null 2>&1 || true; }
bin() { command -v whisper-cli || command -v whisper-cpp || true; }
recording() { [ -f "$pidf" ] && kill -0 "$(cat "$pidf")" 2>/dev/null; }

start() {
    recording && return 0
    [ -n "$(bin)" ] && [ -f "$model" ] || { ui setup; return 1; }
    rm -f "$wav"
    pw-record --rate 16000 --channels 1 --format s16 "$wav" >/dev/null 2>&1 &
    echo $! > "$pidf"
    ui listening
}

stop() {
    recording || return 0
    kill -INT "$(cat "$pidf")" 2>/dev/null; rm -f "$pidf"; sleep 0.25
    ui working
    lang="${NR_DICTATE_LANG:-auto}"
    text=$("$(bin)" -m "$model" -f "$wav" -l "$lang" -nt -np -t "$(nproc)" 2>/dev/null \
        | tr '\n' ' ' | sed -E 's/\[[^]]*\]//g; s/\([^)]*\)//g; s/  +/ /g; s/^ +| +$//g')
    rm -f "$wav"
    if [ -z "$text" ]; then ui idle; return 0; fi
    printf '%s' "$text" | wl-copy
    # terminals paste with Ctrl+Shift+V, everything else with Ctrl+V
    cls=$(hyprctl activewindow -j | python3 -c "import json,sys;print(json.load(sys.stdin).get('class','').lower())" 2>/dev/null)
    case "$cls" in
        *kitty*|*foot*|*alacritty*|*wezterm*|*ghostty*|*konsole*|*terminal*|*ptyxis*|*kgx*|*xterm*) mods="CTRL SHIFT" ;;
        *) mods="CTRL" ;;
    esac
    hyprctl dispatch "hl.dsp.send_shortcut({ mods = \"$mods\", key = \"V\" })" >/dev/null
    ui "done:$text"
}

status() {
    b=$(bin)
    printf '{"ready":%s,"whisper":%s,"model":%s,"recording":%s}\n' \
        "$([ -n "$b" ] && [ -f "$model" ] && echo true || echo false)" \
        "$([ -n "$b" ] && echo true || echo false)" \
        "$([ -f "$model" ] && echo true || echo false)" \
        "$(recording && echo true || echo false)"
}

setup() {
    echo "NullRoot: setting up dictation (all on this computer)"; echo
    [ -n "$(bin)" ] || sudo pacman -S --needed whisper-cpp || return 1
    if [ ! -f "$model" ]; then
        mkdir -p "$data"
        echo "Downloading the speech model (about 150 MB, once)…"
        curl -fL --progress-bar -o "$model.part" \
            "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/$(basename "$model")" && mv "$model.part" "$model" || return 1
    fi
    echo; echo "Done. Hold Super+Alt+D, talk, and let go."
}

case "${1:-}" in
    start) start ;;
    stop) stop ;;
    toggle) if recording; then stop; else start; fi ;;
    status) status ;;
    setup) setup ;;
    *) sed -n '2,9p' "$0" ;;
esac
