#!/bin/sh
# NullRoot-Shell: the Claude Code hook (Settings → Accounts → Claude Code gives
# you the lines for your Claude settings). The work is in claude_hook.py.
exec python3 -I "$(dirname "$(readlink -f "$0")")/claude_hook.py"
