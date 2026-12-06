#!/usr/bin/env bash
# Install an AUR helper (paru or yay) from the AUR. Settings → System runs this
# in a terminal, so you see the password prompt and makepkg's questions.
#   aurhelper.sh install paru|yay
# Uses the -bin package (prebuilt by the helper's own authors), so nothing has to compile.
set -euo pipefail

name=${2:-}
if [[ ${1:-} != install || ( $name != paru && $name != yay ) ]]; then
    echo "usage: $0 install paru|yay" >&2
    exit 2
fi
if [[ $EUID -eq 0 ]]; then
    echo "Run this as your own user, not root (makepkg refuses to run as root)." >&2
    exit 1
fi
if command -v "$name" >/dev/null; then
    echo "$name is already installed: $(command -v "$name")"
    exit 0
fi

echo "Getting what's needed to build AUR packages (base-devel, git)…"
sudo pacman -S --needed --noconfirm base-devel git

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
echo
echo "Downloading $name-bin from the AUR…"
git clone --depth 1 "https://aur.archlinux.org/$name-bin.git" "$work/$name-bin"
cd "$work/$name-bin"
makepkg -si --noconfirm

echo
if command -v "$name" >/dev/null; then
    echo "$name is ready. NullRoot will use it for AUR apps and updates."
else
    echo "$name didn't install; see the messages above." >&2
    exit 1
fi
