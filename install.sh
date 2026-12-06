#!/usr/bin/env bash
# NullRoot-Shell dependency installer
set -e
sudo pacman -S --needed \
    quickshell qt6-svg qt6-imageformats \
    ttf-material-symbols-variable ttf-roboto noto-fonts-emoji kdeconnect sshfs \
    adw-gtk-theme qt6ct git \
    networkmanager pipewire wireplumber upower \
    matugen brightnessctl bluez bluez-utils libnotify python \
    grim slurp ffmpeg qt6-multimedia-ffmpeg
fc-cache -f >/dev/null

# "NullRoot Settings" in the launcher
here="$(cd "$(dirname "$0")" && pwd)"
mkdir -p ~/.local/share/applications
cp "$here/system/applications/nullroot-settings.desktop" ~/.local/share/applications/

echo "Done. Run:  qs -p ~/NullRoot-Shell"
