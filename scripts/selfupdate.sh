#!/usr/bin/env bash
# NullRoot-Shell updating itself from its git repository.
#
#   selfupdate.sh check     JSON: {behind, ahead, dirty, branch, version, latest, changes:[...]}
#   selfupdate.sh apply     pull, run new migrations, restart the shell safely
#   selfupdate.sh restart   restart the shell (the new one must load before the old one stops)
#
# Migrations: scripts/migrations/NNN-name.sh run once each, in order, after an
# update (they fix up configs when something moves). Done ones are listed in
# ~/.local/state/nullroot/migrations.done
set -u
dir=$(cd "$(dirname "$0")/.." && pwd)
state="${XDG_STATE_HOME:-$HOME/.local/state}/nullroot"
mkdir -p "$state"
done_file="$state/migrations.done"
g() { git -C "$dir" "$@"; }

json_str() { python3 -c 'import json,sys; print(json.dumps(sys.stdin.read().strip()))'; }

check() {
    if ! g rev-parse --git-dir >/dev/null 2>&1; then
        echo '{"error":"not a git checkout"}'; return
    fi
    g fetch --quiet --tags 2>/dev/null
    up=$(g rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null)
    behind=0; ahead=0; changes="[]"
    if [ -n "$up" ]; then
        behind=$(g rev-list --count "HEAD..$up")
        ahead=$(g rev-list --count "$up..HEAD")
        changes=$(g log --format=%s "HEAD..$up" | head -20 | python3 -c 'import json,sys; print(json.dumps([l.strip() for l in sys.stdin if l.strip()]))')
    fi
    dirty=false; [ -n "$(g status --porcelain --untracked-files=no)" ] && dirty=true
    version=$(cat "$dir/VERSION" 2>/dev/null || echo "?")
    latest=$( [ -n "$up" ] && g show "$up:VERSION" 2>/dev/null || echo "$version")
    printf '{"behind":%s,"ahead":%s,"dirty":%s,"branch":%s,"version":%s,"latest":%s,"changes":%s}\n' \
        "$behind" "$ahead" "$dirty" "$(g rev-parse --abbrev-ref HEAD | json_str)" \
        "$(echo "$version" | json_str)" "$(echo "$latest" | json_str)" "$changes"
}

migrate() {
    touch "$done_file"
    for m in "$dir"/scripts/migrations/[0-9]*.sh; do
        [ -f "$m" ] || continue
        name=$(basename "$m")
        grep -qx "$name" "$done_file" && continue
        echo "migration: $name"
        if NR_DIR="$dir" bash "$m"; then echo "$name" >> "$done_file"; else echo "  failed: $name (will try again next update)"; fi
    done
}

restart() {
    # started the way Hyprland starts it (system/hyprland/nullroot.lua): installed in
    # ~/.config/quickshell/nullroot it runs as "qs -c nullroot", anywhere else as "qs -p <dir>"
    if [ "$dir" = "$HOME/.config/quickshell/nullroot" ]; then
        set -- -c nullroot
    else
        set -- -p "$dir"
    fi
    # the running shell, however it was started (only this one: other Quickshell shells stay)
    old=$({ pgrep -f "^(qs|quickshell) -c nullroot\$"; pgrep -f "^(qs|quickshell) -p $dir/?\$"; } | sort -u | tr '\n' ' ')
    run="/run/user/$(id -u)/quickshell/by-id"
    before=$(ls -t "$run" 2>/dev/null | head -1)
    # at the size from Settings → Display → NullRoot size
    size=$(cat "${XDG_STATE_HOME:-$HOME/.local/state}/nullroot/shell-size" 2>/dev/null)
    case "$size" in 0.[5-9]*|1.[0-9]*|2|2.0) [ "$size" != 1 ] && pre="env QT_SCALE_FACTOR=$size " ;; esac
    if command -v hyprctl >/dev/null; then
        hyprctl dispatch "hl.dsp.exec_cmd(\"${pre:-}qs $*\")" >/dev/null 2>&1 || setsid ${pre:-} qs "$@" >/dev/null 2>&1 &
    else
        setsid ${pre:-} qs "$@" >/dev/null 2>&1 &
    fi
    for _ in $(seq 1 40); do
        sleep 0.5
        new=$(ls -t "$run" 2>/dev/null | head -1)
        [ "$new" != "$before" ] || continue
        log=$(qs log -i "$new" 2>/dev/null)
        if echo "$log" | grep -q "Configuration Loaded"; then
            [ -n "$old" ] && kill $old 2>/dev/null
            echo "restarted"; return 0
        fi
        if echo "$log" | grep -q "Failed to load"; then
            echo "the new version failed to load; the old shell keeps running"; echo "$log" | grep ERROR | head -5
            return 1
        fi
    done
    echo "restart timed out; the old shell keeps running"; return 1
}

apply() {
    g rev-parse --git-dir >/dev/null 2>&1 || { echo "not a git checkout"; return 1; }
    before=$(g rev-parse HEAD)
    if [ -n "$(g status --porcelain --untracked-files=no)" ]; then
        echo "keeping your local changes aside (git stash)"
        g stash push -q -m "NullRoot self-update $(date +%F)" || return 1
        stashed=1
    else
        stashed=0
    fi
    if ! g pull --ff-only -q; then
        echo "could not update (your copy has its own commits): run git pull yourself"
        [ "$stashed" = 1 ] && g stash pop -q
        return 1
    fi
    [ "$stashed" = 1 ] && { g stash pop -q || echo "your changes clash with the update; they are kept in git stash"; }
    echo "updated $(echo "$before" | cut -c1-7) → $(g rev-parse --short HEAD)"
    # new keys or window rules: Hyprland reads them on a reload
    if g diff --name-only "$before" HEAD | grep -q '^system/hyprland/' && command -v hyprctl >/dev/null; then
        hyprctl reload >/dev/null 2>&1 && echo "reloaded Hyprland (new keys or rules)"
    fi
    migrate
    restart
}

case "${1:-}" in
    check) check ;;
    apply) apply ;;
    migrate) migrate ;;
    restart) restart ;;
    *) sed -n '2,11p' "$0" ;;
esac
