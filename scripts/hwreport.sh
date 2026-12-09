#!/usr/bin/env bash
# NullRoot-Shell: a hardware report, to help make NullRoot faster on computers like
# this one (Settings → About → Share my hardware). Only the hardware and NullRoot's
# own numbers: no user or computer name, serial numbers, network addresses, files
# or installed apps. Prints the report; nothing is sent from here.
#   hwreport.sh [bar-style]
set -u
dir="$(cd "$(dirname "$0")/.." && pwd)"

cpu=$(grep -m1 "model name" /proc/cpuinfo | cut -d: -f2- | sed 's/^ *//; s/ \+/ /g')
threads=$(nproc)
mhz=$(lscpu 2>/dev/null | awk -F: '/max MHz/ {gsub(/ /,"",$2); printf "%.1f GHz", $2/1000}')
mem=$(awk '/MemTotal/ {printf "%.1f GB", $2/1048576}' /proc/meminfo)
swap=$(awk '/SwapTotal/ {printf "%.1f GB", $2/1048576}' /proc/meminfo)
gpus=$(lspci -k 2>/dev/null | awk '
    function flush() { if (name) print name " (" (drv ? drv : "no driver") ")"; name = ""; drv = "" }
    /^[^ \t]/ { flush(); if ($0 ~ /VGA|3D controller|Display controller/) { name = $0; sub(/^[^ ]+ [^:]+: /, "", name); sub(/ \(rev [0-9a-f]+\)$/, "", name) } next }
    name && /Kernel driver in use:/ { drv = $0; sub(/.*: /, "", drv) }
    END { flush() }')
screens=$(hyprctl monitors -j 2>/dev/null | python3 -I -c '
import json, sys
try:
    for m in json.load(sys.stdin):
        print("%d×%d at %d Hz, scale %g" % (m["width"], m["height"], round(m["refreshRate"]), m["scale"]))
except Exception:
    pass')
disk=$(lsblk -d -n -o ROTA,TYPE,TRAN 2>/dev/null | awk '$2 == "disk" && $3 != "" { print ($1 == "1" ? "hard disk" : ($3 == "nvme" ? "NVMe SSD" : "SSD")) }' | sort -u | paste -sd, -)
[ -z "$disk" ] && disk=$(lsblk -d -n -o ROTA,NAME 2>/dev/null | awk '$2 !~ /^(zram|loop)/ { print ($1 == "1" ? "hard disk" : "SSD") }' | sort -u | paste -sd, -)
battery=no; ls /sys/class/power_supply/BAT* >/dev/null 2>&1 && battery=yes
os=$(. /etc/os-release 2>/dev/null; echo "${PRETTY_NAME:-Linux}")
hypr=$(hyprctl version 2>/dev/null | head -1 | cut -d" " -f2)
qsv=$(qs --version 2>/dev/null | head -1 | cut -d" " -f2)
nr=$(cat "$dir/VERSION" 2>/dev/null)

# what NullRoot and Hyprland use: memory now, CPU over the same 2 seconds
qspid=$(pgrep -f "^(qs|quickshell) (-c nullroot|-p $dir/?)\$" | head -1)
hypid=$(pgrep -x Hyprland | head -1)
ticks() { awk '{print $14 + $15}' "/proc/$1/stat" 2>/dev/null || echo 0; }
qa=$(ticks "${qspid:-0}"); ha=$(ticks "${hypid:-0}")
sleep 2
qb=$(ticks "${qspid:-0}"); hb=$(ticks "${hypid:-0}")
use() {   # pid ticks-before ticks-after -> "N MB, M% CPU"
    [ -n "$1" ] && [ -r "/proc/$1/status" ] || return
    awk -v r="$(awk '/VmRSS/ {print $2}' "/proc/$1/status")" -v d=$(($3 - $2)) -v hz="$(getconf CLK_TCK)" -v n="$threads" \
        'BEGIN { printf "%d MB, %.1f%% CPU", r / 1024, d / hz / 2 * 100 / n }'
}
nruse=$(use "$qspid" "$qa" "$qb"); hyuse=$(use "$hypid" "$ha" "$hb")

echo "NullRoot-Shell ${nr:-?}${1:+ · bar: $1}"
echo "System: $os · kernel $(uname -r) · Hyprland ${hypr:-?} · Quickshell ${qsv:-?}"
echo "Processor: $cpu ($threads threads${mhz:+, up to $mhz})"
echo "Memory: $mem · swap $swap"
while IFS= read -r g; do [ -n "$g" ] && echo "Graphics: $g"; done <<<"$gpus"
while IFS= read -r s; do [ -n "$s" ] && echo "Screen: $s"; done <<<"$screens"
echo "Disk: ${disk:-?} · battery: $battery"
echo "NullRoot uses: ${nruse:-not running} · Hyprland: ${hyuse:-?} (idle, now)"
