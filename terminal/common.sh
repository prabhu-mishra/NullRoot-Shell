# NullRoot-Shell: shared by terminal/zshrc and terminal/bashrc

# Wallpaper colours (written by scripts/theme.py): NR_PRIMARY, NR_ERROR, ...
[ -r "$HOME/.config/nullroot/shell-colors.sh" ] && . "$HOME/.config/nullroot/shell-colors.sh"
# Your choices from NullRoot Settings → Terminal: NR_PROMPT, NR_GREETING, NR_TRANSIENT
NR_PROMPT=pills NR_GREETING=1 NR_TRANSIENT=1
[ -r "$HOME/.config/nullroot/terminal.sh" ] && . "$HOME/.config/nullroot/terminal.sh"

# Prompt style: pills / minimal use NullRoot's coloured copies; "own" = your ~/.config/starship.toml
case "$NR_PROMPT" in
    pills|minimal) [ -r "$HOME/.config/nullroot/starship-$NR_PROMPT.toml" ] &&
        export STARSHIP_CONFIG="$HOME/.config/nullroot/starship-$NR_PROMPT.toml" ;;
    *) unset STARSHIP_CONFIG ;;
esac

# Terminals other than kitty (foot, alacritty…) get the wallpaper colours this way
[ "$TERM" != "xterm-kitty" ] && [ -r "$HOME/.local/state/nullroot/sequences.txt" ] &&
    cat "$HOME/.local/state/nullroot/sequences.txt"

export EDITOR="${EDITOR:-nano}"
export BAT_THEME="base16"          # bat follows the terminal's (wallpaper) colours
command -v bat >/dev/null && export MANPAGER="sh -c 'col -bx | bat -l man -p'"

# ── ls / cat / grep ──
if command -v eza >/dev/null; then
    alias ls='eza --icons=auto --group-directories-first'
    alias l='eza -1 --icons=auto --group-directories-first'
    alias ll='eza -l --icons=auto --group-directories-first --git --time-style=relative'
    alias la='eza -a --icons=auto --group-directories-first'
    alias lla='eza -la --icons=auto --group-directories-first --git --time-style=relative'
    alias lt='eza --tree --level=2 --icons=auto'
else
    alias ls='ls --color=auto'
    alias l='ls -1 --color=auto'
    alias ll='ls -lh --color=auto'
    alias la='ls -A --color=auto'
    alias lla='ls -lAh --color=auto'
fi
command -v bat >/dev/null && alias cat='bat -pp'
alias grep='grep --color=auto'
alias ip='ip -color=auto'
alias ..='cd ..'
alias ...='cd ../..'
alias clear="printf '\033[2J\033[3J\033[1;1H'"   # also clears kitty's scrollback
alias pamcan=pacman
[ "$TERM" = "xterm-kitty" ] && alias ssh='kitten ssh'   # remote side gets kitty's terminfo
[ -x "$HOME/.config/fastfetch/fetch.sh" ] && alias fastfetch="$HOME/.config/fastfetch/fetch.sh"
alias nr="qs -p \"${NR_TERM%/terminal}\""                 # nr ipc call settings toggle …

# ── git shortcuts (zsh turns these into the full command when you press space) ──
NR_GIT_ABBRS=(
    "lg=lazygit" "gs=git status" "gd=git diff" "ga=git add ." "gc=git commit -m"
    "gca=git commit -am" "gp=git push" "gpl=git pull" "gl=git log --oneline --graph --decorate -20"
    "gsw=git switch" "gsm=git switch main" "gb=git branch" "gbd=git branch -d"
    "gco=git checkout" "gsh=git show" "gst=git stash" "gsp=git stash pop"
)

mkcd() { mkdir -p -- "$1" && cd -- "$1"; }
# extract any archive: x file.tar.gz
x() {
    case "$1" in
        *.tar.gz|*.tgz) tar xzf "$1" ;;  *.tar.xz) tar xJf "$1" ;;  *.tar.zst) tar --zstd -xf "$1" ;;
        *.tar.bz2) tar xjf "$1" ;;        *.tar) tar xf "$1" ;;      *.zip) unzip "$1" ;;
        *.7z) 7z x "$1" ;;                *.rar) unrar x "$1" ;;     *.gz) gunzip "$1" ;;
        *) echo "x: don't know how to extract '$1'" >&2; return 1 ;;
    esac
}

. "$NR_TERM/greeting.sh"
