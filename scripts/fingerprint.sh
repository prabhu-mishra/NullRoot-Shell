#!/usr/bin/env bash
# NullRoot-Shell fingerprint: status, or set it up for sudo and polkit prompts.
#   fingerprint.sh status   JSON: {reader, fprintd, enrolled, sudo}
#   fingerprint.sh setup    run in a terminal: installs fprintd, enrolls a finger, adds it to sudo/polkit
#   fingerprint.sh remove   takes it out of sudo/polkit again
set -u
LINE="auth sufficient pam_fprintd.so"
reader() {
    # USB ids of fingerprint readers libfprint knows, by vendor
    lsusb 2>/dev/null | grep -qiE " (06cb|27c6|04f3|138a|1c7a|10a5|2808|298d|0483|147e|1491|08ff|5110|2541|05ba|061a|0a5c):| fingerprint"
}
status() {
    r=false; reader && r=true
    f=false; command -v fprintd-list >/dev/null && f=true
    e=false; $f && fprintd-list "$USER" 2>/dev/null | grep -q "#" && e=true
    s=false; grep -q pam_fprintd /etc/pam.d/sudo 2>/dev/null && s=true
    printf '{"reader":%s,"fprintd":%s,"enrolled":%s,"sudo":%s}\n' "$r" "$f" "$e" "$s"
}
addpam() {
    f=/etc/pam.d/$1
    [ -f "$f" ] || return
    grep -q pam_fprintd "$f" && return
    sudo cp -n "$f" "$f.bak-nullroot"
    sudo sed -i "0,/^auth/s//$LINE\n&/" "$f"
}
setup() {
    reader || { echo "No fingerprint reader found on this computer."; return 1; }
    sudo pacman -S --needed fprintd || return 1
    echo; echo "Touch the reader a few times when asked."
    fprintd-enroll "$USER" || return 1
    addpam sudo; addpam polkit-1; addpam system-local-login
    echo; echo "Done: sudo and password prompts now take your finger too."
}
remove() {
    for n in sudo polkit-1 system-local-login; do
        [ -f "/etc/pam.d/$n" ] && sudo sed -i '/pam_fprintd.so/d' "/etc/pam.d/$n"
    done
    echo "Fingerprint taken out of sudo and polkit."
}
case "${1:-}" in status) status ;; setup) setup ;; remove) remove ;; *) sed -n '2,5p' "$0" ;; esac
