#!/usr/bin/env bash
# NullRoot-Shell system snapshots (btrfs + snapper, bootable from Limine).
#
#   snapshots.sh status          JSON: {ready, btrfs, snapper, limine, sync, allowed}
#   snapshots.sh list            JSON list of snapshots (needs setup first)
#   snapshots.sh create <text>   take one now
#   snapshots.sh delete <num>    remove one
#   snapshots.sh setup           one-time setup, run in a terminal (asks for sudo)
#
# After setup every pacman install / update / remove takes a snapshot before
# and after (snap-pac), and limine-snapper-sync puts them in the Limine boot
# menu: if an update breaks something, reboot and pick the snapshot.
set -u
cfg=root
have() { command -v "$1" >/dev/null 2>&1; }

status() {
    fs=$(findmnt -no FSTYPE / 2>/dev/null)
    snapper=false; have snapper && snapper=true
    limine=false; pacman -Q limine >/dev/null 2>&1 && limine=true
    sync=false; pacman -Q limine-snapper-sync >/dev/null 2>&1 && sync=true
    allowed=false; $snapper && snapper -c "$cfg" --jsonout list >/dev/null 2>&1 && allowed=true
    ready=false; $allowed && ready=true
    printf '{"ready":%s,"btrfs":%s,"snapper":%s,"limine":%s,"sync":%s,"allowed":%s}\n' \
        "$ready" "$([ "$fs" = btrfs ] && echo true || echo false)" "$snapper" "$limine" "$sync" "$allowed"
}

setup() {
    echo "NullRoot: setting up system snapshots"
    echo
    if [ "$(findmnt -no FSTYPE /)" != btrfs ]; then
        echo "Your / is not btrfs, so snapshots can't work here."; return 1
    fi
    sudo pacman -S --needed snapper snap-pac || return 1
    if ! sudo snapper -c "$cfg" get-config >/dev/null 2>&1; then
        # an empty /.snapshots from another layout would block create-config
        if [ -d /.snapshots ] && ! findmnt /.snapshots >/dev/null; then sudo rmdir /.snapshots 2>/dev/null; fi
        sudo snapper -c "$cfg" create-config / || return 1
    fi
    # you can list / make / delete them without sudo; keep a sane number
    sudo snapper -c "$cfg" set-config "ALLOW_USERS=$USER" "SYNC_ACL=yes" \
        "TIMELINE_CREATE=no" "NUMBER_LIMIT=12" "NUMBER_LIMIT_IMPORTANT=6" "NUMBER_CLEANUP=yes"
    sudo systemctl enable --now snapper-cleanup.timer
    if pacman -Q limine >/dev/null 2>&1; then
        helper=$(command -v paru || command -v yay || true)
        if [ -n "$helper" ]; then
            echo; echo "Adding snapshots to the Limine boot menu (limine-snapper-sync, from the AUR)"
            "$helper" -S --needed limine-snapper-sync limine-mkinitcpio-hook && \
                sudo systemctl enable --now limine-snapper-sync.service
        else
            echo "Install an AUR helper (yay) and then limine-snapper-sync to boot snapshots from Limine."
        fi
    fi
    snapper -c "$cfg" create -d "NullRoot: first snapshot" 2>/dev/null || sudo snapper -c "$cfg" create -d "NullRoot: first snapshot"
    echo; echo "Done. Every install and update now takes a snapshot first."
}

case "${1:-}" in
    status) status ;;
    list) snapper -c "$cfg" --jsonout list 2>/dev/null || echo '{}' ;;
    create) snapper -c "$cfg" create -c number -d "${2:-NullRoot snapshot}" ;;
    delete) [[ "${2:-}" =~ ^[0-9]+$ ]] && snapper -c "$cfg" delete "$2" ;;
    setup) setup ;;
    *) sed -n '2,13p' "$0" ;;
esac
