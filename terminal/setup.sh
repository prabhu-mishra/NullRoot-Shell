#!/usr/bin/env bash
# NullRoot-Shell terminal: installs zsh, starship and friends, hooks the
# configs into ~/.zshrc, ~/.bashrc and kitty, and can make zsh your shell.
set -e
here="$(cd "$(dirname "$0")" && pwd)"

pk=(zsh starship zsh-autosuggestions zsh-syntax-highlighting zsh-completions fzf eza bat zoxide fastfetch ttf-jetbrains-mono-nerd)
# install.sh already got them; asks for sudo only if something is missing
if [ -n "$(pacman -T "${pk[@]}" 2>/dev/null)" ]; then sudo pacman -S --needed --noconfirm "${pk[@]}"; fi
fc-cache -f >/dev/null

line_zsh="[ -r \"$here/zshrc\" ] && source \"$here/zshrc\""
line_bash="[ -r \"$here/bashrc\" ] && . \"$here/bashrc\""
[ -e ~/.zshrc ] || printf '# Your own settings go below the NullRoot line\n' > ~/.zshrc
grep -qF "$here/zshrc" ~/.zshrc || sed -i "1i # NullRoot-Shell terminal (prompt, colours, plugins, aliases)\n$line_zsh\n" ~/.zshrc
grep -qF "$here/bashrc" ~/.bashrc 2>/dev/null || printf '\n# NullRoot-Shell terminal (prompt, colours, aliases)\n%s\n' "$line_bash" >> ~/.bashrc
mkdir -p ~/.config/kitty && touch ~/.config/kitty/kitty.conf
grep -qF "$here/kitty.conf" ~/.config/kitty/kitty.conf || sed -i "1i # NullRoot-Shell look (font, padding, cursor, tabs)\ninclude $here/kitty.conf\n" ~/.config/kitty/kitty.conf

# Recolour everything from the current wallpaper (needs the shell running)
qs -p "$here/.." ipc call theme reload 2>/dev/null || true

if [ "$(basename "$SHELL")" != "zsh" ]; then
    if [[ -n "${NR_YES:-}" ]]; then a=y; else read -rp "Make zsh your default shell? [Y/n] " a; fi
    [[ "$a" =~ ^[Nn] ]] || chsh -s /usr/bin/zsh
fi
echo "Done. Open a new kitty window to see it."
