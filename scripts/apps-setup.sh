#!/usr/bin/env bash
# NullRoot-Shell: set up NullRoot-Apps (AppImages kept like installed apps).
# Double-clicking an AppImage opens it in Install / remove apps, and a systemd user
# timer looks for AppImage updates. Uses the shell's own copy (scripts/nullroot-apps),
# unless NullRoot-Apps is installed on its own (then that one stays in charge).
set -u
dir="${NR_DIR:-$(cd "$(dirname "$0")/.." && pwd)}"
bin="$HOME/.local/bin/nullroot-apps"
tool="$dir/scripts/nullroot-apps"
if [ -f "$bin" ] && [ ! -L "$bin" ]; then
    tool="$bin"                                   # installed on its own
else
    mkdir -p "$HOME/.local/bin"
    ln -sfn "$dir/scripts/nullroot-apps" "$bin"   # the nullroot-apps command
fi
python3 -I "$tool" setup >/dev/null
