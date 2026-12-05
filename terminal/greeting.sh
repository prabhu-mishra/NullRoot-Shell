# NullRoot-Shell terminal greeting (sourced by common.sh in new terminals).
# Turn it off in NullRoot Settings → Terminal, or: export NR_GREETING=0
nr_greeting() {
    command -v fastfetch >/dev/null || return
    # your own setup wins: ~/.config/fastfetch/fetch.sh (random logo) or config.jsonc
    if [ -x "$HOME/.config/fastfetch/fetch.sh" ]; then "$HOME/.config/fastfetch/fetch.sh"; return; fi
    if [ -r "$HOME/.config/fastfetch/config.jsonc" ]; then fastfetch; return; fi
    local here="${NR_TERM:-$HOME/NullRoot-Shell/terminal}"
    local p="${NR_PRIMARY_RGB:-146;206;245}" t="${NR_TERTIARY_RGB:-${p}}"
    fastfetch -c "$here/fastfetch.jsonc" --logo "$here/logo.txt" \
        --logo-color-1 "38;2;$p" --logo-color-2 "38;2;$t" \
        --color-keys "38;2;$p" --color-title "38;2;$t" 2>/dev/null
}
