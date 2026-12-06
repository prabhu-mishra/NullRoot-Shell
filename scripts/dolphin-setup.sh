#!/usr/bin/env bash
# NullRoot: set up Dolphin as a nice, customisable file manager.
#   dolphin-setup.sh          apply the settings (safe to run again)
#   dolphin-setup.sh missing  print the optional packages that aren't installed
#
# What it does (only your own config files; nothing needs sudo):
#  · tabs come back after a restart, full path in the title, archives open like folders
#  · one view for every folder: icons with previews, folders first
#  · previews for pictures, videos, PDFs, fonts, e-books… and files up to 100 MB
#  · right-click: Open terminal here, Open in code editor, Set as wallpaper,
#    Copy path, plus Dolphin's copy / move to the other split view
#  · "Open terminal" (F4 panel aside) uses the terminal you picked in NullRoot
# Colours already come from NullRoot (scripts/apps_theme.py → kdeglobals).
set -euo pipefail

NR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"

# optional packages: name — what you get
OPTIONAL=(
    "ffmpegthumbs:previews for videos"
    "kdegraphics-thumbnailers:previews for PDFs and PostScript"
    "ark:Extract here / Compress in the right-click menu"
    "konsole:the terminal panel at the bottom of Dolphin (F4)"
    "kio-admin:Open as administrator in the right-click menu"
)
missing() {
    for o in "${OPTIONAL[@]}"; do
        p="${o%%:*}"
        pacman -Q "$p" >/dev/null 2>&1 || echo "$p"
    done
}
if [ "${1:-}" = "missing" ]; then missing; exit 0; fi

command -v dolphin >/dev/null || { echo "Dolphin isn't installed: sudo pacman -S dolphin"; exit 1; }
command -v kwriteconfig6 >/dev/null || { echo "kwriteconfig6 is missing (it comes with Dolphin's KDE libraries)"; exit 1; }

w() { kwriteconfig6 --file "$1" --group "$2" --key "$3" "$4"; }

# ── general ──
for kv in \
    RememberOpenedTabs=true ShowFullPathInTitlebar=true BrowseThroughArchives=true \
    GlobalViewProps=true ShowSelectionToggle=true ShowZoomSlider=true ShowToolTips=true \
    OpenNewTabAfterLastTab=true ConfirmClosingMultipleTabs=true HideXTrashFile=true \
    EnlargeSmallPreviews=true RenameInline=true FilterBar=false SplitView=false; do
    w dolphinrc General "${kv%%=*}" "${kv#*=}"
done
w dolphinrc MainWindow MenuBar Disabled

# ── right-click menu: what Dolphin itself offers ──
for k in ShowCopyLocation ShowOpenTerminal ShowOpenInNewTab ShowOpenInSplitView \
         ShowCopyToOtherSplitView ShowMoveToOtherSplitView ShowDuplicateHere ShowAddToPlaces; do
    w dolphinrc ContextMenu "$k" true
done

# ── previews: every thumbnailer KDE ships (missing ones are skipped by Dolphin) ──
w dolphinrc PreviewSettings Plugins "appimagethumbnail,audiothumbnail,blenderthumbnail,comicbookthumbnail,cursorthumbnail,directorythumbnail,djvuthumbnail,ebookthumbnail,exrthumbnail,ffmpegthumbs,fontthumbnail,gsthumbnail,imagethumbnail,jpegthumbnail,kraorathumbnail,mobithumbnail,opendocumentthumbnail,rawthumbnail,svgthumbnail,textthumbnail,windowsexethumbnail,windowsimagethumbnail"
w kdeglobals PreviewSettings MaximumSize 104857600          # local files up to 100 MB
w kdeglobals PreviewSettings EnableRemoteFolderThumbnail false

# ── one view for all folders (only the first time, so your own changes stay) ──
VP="$DATA/dolphin/view_properties/global"
mkdir -p "$VP"
if [ ! -s "$VP/.directory" ]; then
    cat > "$VP/.directory" <<'EOF'
[Dolphin]
Version=4
ViewMode=0
PreviewsShown=true
SortFoldersFirst=true
SortHiddenLast=true
HiddenFilesShown=false
VisibleRoles=Icons_text,Details_text,Details_size,Details_modificationtime,Details_type

[Settings]
HiddenFilesShown=false
EOF
fi

# ── "Open terminal" uses your NullRoot terminal ──
TERM_ID="$(python3 -I "$NR/defaults.py" state 2>/dev/null | python3 -Ic 'import json,sys
d=json.load(sys.stdin)
for c in d.get("categories", []):
    if c.get("id") == "terminal": print(c.get("current") or "")' || true)"
TERM_ID="${TERM_ID%.desktop}"
if [ -n "$TERM_ID" ] && command -v "$TERM_ID" >/dev/null; then
    w kdeglobals General TerminalApplication "$TERM_ID"
    w kdeglobals General TerminalService "$TERM_ID.desktop"
fi

# ── our own right-click actions ──
SM="$DATA/kio/servicemenus"
mkdir -p "$SM"
cat > "$SM/nullroot-folder.desktop" <<EOF
[Desktop Entry]
Type=Service
MimeType=inode/directory;
X-KDE-ServiceTypes=KonqPopupMenu/Plugin
Actions=terminal;editor;
X-KDE-Priority=TopLevel
X-KDE-Submenu=NullRoot

[Desktop Action terminal]
Name=Open terminal here
Icon=utilities-terminal
Exec=sh -c 'cd "\$1" && exec "$NR/nr-open" terminal' _ %f

[Desktop Action editor]
Name=Open in code editor
Icon=code-context
Exec="$NR/nr-open" editor %f
EOF
cat > "$SM/nullroot-file.desktop" <<EOF
[Desktop Entry]
Type=Service
MimeType=application/octet-stream;
X-KDE-ServiceTypes=KonqPopupMenu/Plugin
Actions=editor;copypath;
X-KDE-Submenu=NullRoot

[Desktop Action editor]
Name=Open in code editor
Icon=code-context
Exec="$NR/nr-open" editor %F

[Desktop Action copypath]
Name=Copy full path
Icon=edit-copy-path
Exec=sh -c 'printf %s "\$1" | wl-copy' _ %f
EOF
cat > "$SM/nullroot-wallpaper.desktop" <<EOF
[Desktop Entry]
Type=Service
MimeType=image/jpeg;image/png;image/webp;image/gif;video/mp4;video/webm;video/x-matroska;video/quicktime;
X-KDE-ServiceTypes=KonqPopupMenu/Plugin
Actions=wallpaper;
X-KDE-Priority=TopLevel

[Desktop Action wallpaper]
Name=Set as wallpaper
Icon=preferences-desktop-wallpaper
Exec=qs -p "$(dirname "$NR")" ipc call wallpaper set %f
EOF
chmod +x "$SM"/nullroot-*.desktop

echo "Dolphin is set up. Close and reopen it to see everything."
m="$(missing | tr '\n' ' ')"
if [ -n "${m// /}" ]; then
    echo
    echo "Optional, for more:"
    for o in "${OPTIONAL[@]}"; do
        p="${o%%:*}"; pacman -Q "$p" >/dev/null 2>&1 || echo "  $p — ${o#*:}"
    done
    echo "  sudo pacman -S $m"
fi
