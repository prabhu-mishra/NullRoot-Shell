

Uploading ShowCase-2x-github.mp4…

<p align="center"><img src="assets/banner.png" alt="NullRoot-Shell" width="100%"></p>

# NullRoot-Shell

A Material 3 Expressive desktop shell for **Hyprland**, built with **Quickshell**.
Everything takes its colours from your wallpaper and moves with springy, slightly
bouncy animations.

## See it move

<p align="center"><a href="https://github.com/prabhu-mishra/NullRoot-Shell/releases/tag/v1.18.2"><img src="assets/showcase.jpg" alt="NullRoot-Shell showcase video (2:51)" width="85%"></a></p>

A tour at 2x speed: widgets, Settings, themes, the control centre, the lock screen and more. The video is attached to the [v1.18.2 release](https://github.com/prabhu-mishra/NullRoot-Shell/releases/tag/v1.18.2), so it doesn't add to the size of the repo.

## Features

| | |
|---|---|
| **Bar** | Two styles: floating **islands** (default) or one full-width **strip** that curves into the screen corners. Start button (the NullRoot logo, it wiggles when you point at it), cookie-shaped active workspace, now playing with spinning album art, tray, date/time, notifications, Wi-Fi / Bluetooth / volume / mic / battery, power |
| **Wallpaper colours** | Pick a wallpaper and the whole shell, kitty and Hyprland borders recolour (via matugen). Or pick a ready-made theme instead (Settings → Appearance → Colours → *Colours from*): Nord, Gruvbox, Nightfox / Dayfox, Tokyo Night, Catppuccin (Mocha / Latte), Dracula, Rosé Pine, Everforest, Kanagawa, each in dark and light where it has one, with its own accent colours to lead with; the shell, terminal, borders and apps all follow. |
| **App colours** | Your other apps follow too: GTK 3/4 (libadwaita), Qt/KDE (Dolphin, KDE Connect via a KDE colour scheme + qt6ct), Firefox (rounded Material tabs and toolbar), Discord (Vesktop/Vencord), VS Code and Spotify (spicetify). Each group has its own switch in Settings → Appearance → App colours |
| **Wallpaper dock** | Endless bottom carousel; the shell draws the wallpaper itself with a crossfade (no hyprpaper/swww needed) |
| **Wallpaper check** | Settings → *Wallpaper* → **Check wallpapers** (or `ipc call wallpaper check`, or `scripts/wallcheck.py`) finds pictures that are broken (empty, not a picture, won't open), damaged (cut off, corrupt), carry junk after the picture, or have the wrong extension. Shows what it found first; **Fix them** puts broken ones in the Trash, trims the junk (the original goes to the Trash) and renames mislabelled ones. Your current wallpaper is never touched, and nothing is deleted for good. |
| **Icons & cursor** | Settings → *Icons & cursor*: every installed icon theme and cursor theme with a preview (cursor pictures are read straight from the theme's Xcursor files), pick one and it's used everywhere: GTK and Qt apps, Dolphin, X apps, Hyprland and NullRoot itself (the cursor changes right away and comes back after each login; the launcher, tray and notifications show new icons after *Restart NullRoot*). Pointer size 24–48. *Get more themes* installs Papirus, Dracula, Tela Circle Dracula, Bibata, Catppuccin, Capitaine and more in a terminal; they show up by themselves when done. |
| **Launcher** | M3 search: fuzzy matching, most-used apps first, terminal apps open in kitty |
| **Control centre** | Wi-Fi and Bluetooth tiles that open their own pages (join networks, pair devices), round toggles (silent, mic, dark mode, screenshot, widgets), tall volume + brightness sliders beside the music, CPU/RAM/disk/battery gauges, notification history |
| **Desktop widgets** | 25 kinds, most with several looks. Right-click the desktop → *Add widgets*: a gallery slides in from the left with categories and a live preview of every look; click one, or hold it and drag it onto the desktop. *Edit widgets* to move, resize (−/+), set options (⚙), restyle (🎨) or remove. Clock (digital, stacked, analog with numbers / dots / lines, seconds and a date bubble or turning badge, shape, world, pixel, quote), calendar (month, week + agenda, today), now playing (card, disc, pill), system (rings, bars, graph), day progress (bars, rings, year dots), battery (ring, bar with your phone), sticky notes, weather (now, hourly curve, week), sun arc, timer / Pomodoro, to-do (Momo's tasks), network speed graph, temperatures with power profile, photo frame (card, polaroid, shape), your colours, synced lyrics (lrclib.net), audio visualiser (bars, mirror, wave, ring, dots, aurora; needs cava), GitHub contributions, fetch card, Steam games, phone (KDE Connect), quick toggles, your own text (font, colour, alignment), stickers (pictures and GIFs, drop a file on it), a user card with a greeting |
| **Terminal** | Starship prompt made of Material 3 pills, zsh (autosuggestions, syntax highlighting, completion menu) and bash, fzf, eza, bat, zoxide, and a kitty look, all in your wallpaper colours. Set up with `terminal/setup.sh` |
| **Default apps** | Pick your browser, terminal, code editor, AI agent, file manager, video/music player, image and PDF viewer, archive and email app; one-click installs for missing ones. Super+W/E/B/N/G start them (`scripts/nr-open`). With Dolphin as your file manager, *Set up Dolphin* there (or `scripts/dolphin-setup.sh`) turns on tabs that come back, previews for pictures, videos and PDFs, one tidy view for every folder, and right-click actions: open a terminal or your code editor here, set as wallpaper, copy the path. |
| **Plugins** | Your own plugin system: add parts to the bar, desktop, control centre and launcher, or run things in the background. Nothing is preinstalled; manage them in Settings → Plugins |
| **NullRoot Settings** | A settings app for the whole desktop: light/dark, colour style, font, rounding, animations, wallpaper, bar modules and clock, control centre, widgets, notifications, and live Hyprland options (gaps, borders, blur, shadows, layout, keyboard layouts, mouse, touchpad) |
| **Notifications** | Built-in notification daemon: popups with images and action buttons, history, do-not-disturb |
| **OSD** | Volume / brightness popup |
| **Lock screen** | Blurred wallpaper, two-tone clock, now playing, PAM password check. Widgets anywhere on it (Settings → *Lock screen*): calendar, day progress, weather, sun, battery, phone, timer, to-do, system, temperatures, network, lyrics, visualiser and more; only to look at, nothing private. *Edit layout* opens it without locking to drag them anywhere, resize them, change their look, add or remove them (`qs -p ~/NullRoot-Shell ipc call lock edit`; `lock preview` just shows it). |
| **Login screen (SDDM)** | Settings → *Lock screen* → *Login screen*: a NullRoot theme for SDDM that looks like the lock screen (blurred wallpaper, two-tone clock, the shape-per-character password pill, session picker, sleep / restart / power off). It follows your wallpaper, colours, font and clock by itself; choose the background, blur, darkness, stacked or one-line clock, seconds, greeting and power buttons. *Try it* shows it in a window without logging out. Installing needs `sudo` once (the page opens a terminal with the line); `sddm-install.sh remove` puts SDDM's own theme back. |
| **Momo, your companion** | Peeks from a screen corner and comes out on `SUPER + M` or a click. Talk to her in Hinglish or English: reminders ("5 baje mummy ko call yaad dilana"), timers and Pomodoro, tasks, a journal, volume/brightness, night light, themes, screenshots, apps, weather, system status, music, maths. She speaks up only when it helps: task due, timer done, low battery, PC hot, time for a break. Hides in fullscreen. Optional AI (any OpenAI-compatible API, Ollama, or Anthropic) for free chat; Settings → Companion |
| **Phones (KDE Connect)** | Your phone and tablet in Control centre → Phones: battery (also in the bar), ring to find it, send files or the clipboard, browse its storage, SMS. Phone notifications, clipboard and media sync on their own. Screenshots get a *Phone* button. Momo knows too: "phone kahan hai". Set up: install the KDE Connect app on the device, same Wi-Fi, tap it to pair |
| **Android (ADB)** | Control centre → *Android* (`qs -p ~/NullRoot-Shell ipc call controlcenter page android`): phones on USB or Wi-Fi and emulators, with Android version and battery. Mirror or record the screen (scrcpy), install APKs (pick them, or drop them on a phone), screenshot (saved and copied), logcat (warnings and errors) and a shell in your terminal, USB → Wi-Fi in one tap, wireless pairing with a QR code (scan it from Wireless debugging; needs `qrencode`) or a pairing code, start your emulators. A notification when a phone connects. Needs `android-tools` (and `scrcpy`); the page installs them. |
| **Ports** | Control centre → *Ports* (`ipc call controlcenter page ports`): your dev servers with their project, command, port and how long they've run, and whether they're open to your network. Open it, open it on your phone (a QR for the LAN address), copy the link, open the project in your editor, stop it (tap again to force). *Free it* stops whatever of yours holds a port ("port 3000 is in use"). Other apps that listen are listed below. Only your own processes, no sudo. |
| **Claude in the notch** | With the notch or island bar: when Claude Code asks for permission, the notch opens on your screen with what it wants to run, edit or open, and you answer there: **Allow**, **Always** (the rule Claude offers, like `Bash(npm run build:*)`), **Deny**, **Deny & stop**, or **In terminal**. Nothing is allowed without you; an unanswered request goes back to the terminal after the time you set. While Claude works, a little **Bit** (NullRoot's own pixel creature) hops next to the time; when it's done the notch says so for a moment. Open the notch → **Claude** tab: Bit's playground (it wanders, hops, says hi when you poke it, naps when nothing happens) and every session with what it's doing; click one to go to its terminal. Set up once in Settings → *Accounts* → *Claude Code in the notch* (copy the hook lines into your Claude settings). `ipc call claude tab` opens the tab, `ipc call claude answer allow` answers. With a normal bar, Claude asks in the terminal and you get a notification. |
| **Accounts** | Settings → *Accounts*, log in once and it stays after every restart. **Google Drive**, as many accounts as you like (rclone): each at `~/Drives/<name>` and in Dolphin, space used, connect / disconnect, back up folders to it every 30 minutes, optionally off while locked. **Claude Code** profiles: another account with its own login and history, in the launcher as *Claude (name)*. **GitHub**: switch account in one tap, add or log out. **Git**: the name and email you commit as, and a different one for a folder like `~/work`. |
| **Session screen** | Lock, sleep, log out, restart, shut down on M3 Expressive shaped buttons |
| **Keyboard shortcuts** | `SUPER + K` shows every bind from your `hyprland.lua`, grouped and searchable (`scripts/keybinds.py` names them from your comments or what they run) |
| **Install / remove apps** | `SUPER + SHIFT + I`: search the Arch repos and the AUR, or browse what you installed; Install / Remove runs pacman or yay in a terminal |
| **Web apps** | Any website as its own app window with its own icon in the launcher (Brave, Chromium, Chrome, Vivaldi, Edge `--app` windows); quick-add WhatsApp, ChatGPT, YouTube… Settings → Web apps |
| **System** | Settings → System: NullRoot updates itself from git (runs `scripts/migrations/` and restarts safely), system updates, btrfs snapshots with snapper + snap-pac that boot from Limine, one-click developer tools (Node, Rust, Go, Python + uv, Docker, PostgreSQL…), fingerprint for sudo |
| **Themes from a URL** | Paste a git URL in Settings → Appearance; NullRoot themes (`theme.json`) and themes made for other Hyprland setups (colour files + `backgrounds/`) both work |
| **Screensaver** | After a few idle minutes: expressive shapes drifting in your colours and a wandering clock |
| **Workspace layouts** | Each workspace tiles, scrolls (columns) or floats: `SUPER + SHIFT + L` cycles, the bar shows which. Floating windows get a small titlebar (minimize, maximize, tile, close); minimized windows wait in a bar chip |
| **Notifications, smarter** | Popups from one app stack (hover to fan out), snooze one app for 30 min / 1 h / 4 h / until tomorrow, buttons that fit the message (open the link, copy the code or number), inline reply where the app allows it, and the last 24 hours kept after you clear them |
| **Screenshot card** | After a screenshot: a preview in the corner with Edit, Copy, Folder, Phone and Delete for 10 seconds |
| **Touchpad gestures** | 3 fingers: ← → workspaces, ↑ overview, ↓ control centre. 4 fingers: ← → take the window along, ↑ launcher, ↓ fullscreen |
| **Screens** | Settings → Display: drag your screens into place, resolution and refresh rate, rotation, mirror. Each screen can show its own workspaces in the bar |
| **Agents** | `SUPER + CTRL + X`: Claude Code, Codex, Gemini CLI and other coding agents in one list; star your default, open one, or install more. `` SUPER + ` `` drops down a console with your agent that keeps running when hidden |
| **Dictation** | Hold `SUPER + ALT + D`, talk, let go: the words are typed where you are. whisper.cpp, on your computer only (Hindi and English); set up in Settings → Keyboard & mouse |
| **Live wallpapers** | Put a video (mp4, webm, mkv, mov) in `~/Pictures/Wallpapers`: it loops, muted, and pauses while something is fullscreen. Colours come from a frame of it. Picking a theme plays a short intro |
| **Language & region** | Date order, week start, 24 h clock, °C/°F, your time zone, clocks for other cities in the clock popup, and the language your apps use |
| **Hardware check** | Settings → System: CPU microcode, GPU drivers, memory and swap, drive space and health, battery wear, temperature, Wi-Fi, Bluetooth, sound, firmware, each with a Fix button when there is one |
| **Developer mode** | One switch (Control centre → Developer, Settings → System → Mode, or `qs -p ~/NullRoot-Shell ipc call mode toggle`) for when you work: animations off in the shell and Hyprland, no blur, shadows or dimming, a plain window border, desktop widgets and their background polling off, a live wallpaper stops. Your IDE, emulator and browser get the GPU and CPU, and the laptop runs cooler. A `<>` in the bar shows it's on; *Normal* puts every setting back the way you had it. |
| **Notch & Island** | Two more bar types in Settings → Bar → Style (next to Islands and Strip), with no bar at all. *Notch*: a black notch hangs from the top edge; *Island*: a floating pill in your colours. Resting it shows the time, a dot for unread notifications and the battery; while music plays the cover and a live cava visualiser. Click it (or `qs -p ~/NullRoot-Shell ipc call bar open`) and it opens into the whole bar: workspaces, battery, notifications, the player with controls, tray, Wi-Fi / sound and power. Dynamic-island pop-ups grow out of the notch; it hides for fullscreen apps. |
| **Welcome** | A short tour on first start (look, keys, extras); again with `qs -p ~/NullRoot-Shell ipc call welcome open` |

## Install (Arch Linux)

```sh
git clone https://github.com/prabhu-mishra/NullRoot-Shell ~/NullRoot-Shell
~/NullRoot-Shell/install.sh            # quickshell, fonts, matugen, brightnessctl… + Settings launcher entry
qs -p ~/NullRoot-Shell                 # run it (hot-reloads when you edit files)
```

Then add the lines from [`system/hyprland/hyprland.lua`](system/hyprland/hyprland.lua) to your Hyprland config.

NullRoot-Shell is the notification daemon, so stop any other one first
(e.g. `systemctl --user mask --now dunst`).

Wallpapers go in `~/Pictures/Wallpapers` (new files show up instantly).

## Terminal

```sh
~/NullRoot-Shell/terminal/setup.sh     # zsh, starship, plugins, Nerd Font; offers to make zsh your shell
```

Ideas borrowed (as fresh code) from Caelestia and illogical-impulse, made for zsh and bash
instead of fish: git abbreviations that expand on space (`gs` → `git status`), a transient
prompt that shrinks old prompts to `❯`, a fastfetch greeting, and wallpaper colours sent to
any terminal (foot, alacritty…), not just kitty. Choose the prompt style (Pills / Minimal /
your own) and toggles in **NullRoot Settings → Terminal**.

It adds one line to `~/.zshrc`, `~/.bashrc` and kitty's config, so your own settings stay
yours. The prompt lives in `terminal/starship.toml`; its colours are filled in from the
wallpaper into `~/.config/starship.toml` (an existing starship config of your own is left alone).

## Plugins

A plugin is a folder in `~/.config/nullroot/plugins/` with a `plugin.json` and one QML
file per part (`bar`, `desktop`, `controlCenter`, `launcher`, `daemon`, `settings`).
Plugins can use NullRoot's theme and components (`import qs.config`, `import qs.components`).

```sh
~/NullRoot-Shell/scripts/plugin.py new "Pomodoro" bar cc settings   # working starter
~/NullRoot-Shell/scripts/plugin.py install https://github.com/you/plugin
qs -p ~/NullRoot-Shell ipc call plugins enable pomodoro
```

Or do it all from **NullRoot Settings → Plugins**. The full guide is in
[`plugins/template/README.md`](plugins/template/README.md).

## Keybinds

| Keys | Action |
|---|---|
| `SUPER + A` (or `R`) | Launcher |
| `SUPER + W` | Terminal |
| `SUPER + Q` | Close window |
| `SUPER + F` | Full screen ↔ normal |
| `SUPER + C` | Control centre |
| `SUPER + SHIFT + W` | Wallpaper dock |
| `SUPER + I` | NullRoot Settings |
| `SUPER + K` | Every shortcut, searchable |
| `SUPER + SHIFT + I` | Install / remove apps |
| `SUPER + M` | Momo (`SUPER + SHIFT + M` logs out) |
| `SUPER + SHIFT + N` | Notification panel |
| `SUPER + SHIFT + L` / `SUPER + ALT + L` | Workspace layout: tiling → scrolling → floating (and back) |
| `SUPER + ALT + M` | Minimize (`SUPER + SHIFT + ALT + M` brings it back) |
| `SUPER + CTRL + X` | Agents |
| `` SUPER + ` `` | Drop-down agent console |
| `SUPER + ALT + D` (hold) | Dictation |
| `SUPER + CTRL + ,` / `.` | Focus the previous / next screen (add `SHIFT` to take the window) |
| `SUPER + L` | Lock |
| `SUPER + Esc` | Session screen |
| Brightness keys | Brightness (with OSD) |

Inside panels: arrows / `h` `l` to move, `Enter` to confirm, `Esc` to close.
Wallpaper dock: `R` random. Session screen: `L` `S` `E` `R` `P` shortcuts.

Everything is also scriptable:

```sh
qs -p ~/NullRoot-Shell ipc show                          # list all targets
qs -p ~/NullRoot-Shell ipc call wallpaper set ~/pic.jpg
qs -p ~/NullRoot-Shell ipc call notifications dnd
qs -p ~/NullRoot-Shell ipc call bar style strip          # or: islands
qs -p ~/NullRoot-Shell ipc call settings open windows    # open Settings on a page
qs -p ~/NullRoot-Shell ipc call controlcenter page wifi  # or: bluetooth
qs -p ~/NullRoot-Shell ipc call widgets edit             # arrange desktop widgets
qs -p ~/NullRoot-Shell ipc call widgets gallery time     # the add-widgets gallery on a category
qs -p ~/NullRoot-Shell ipc call mode toggle              # Normal <-> Developer mode
qs -p ~/NullRoot-Shell ipc call bar style notch          # bar type: islands, strip, notch, island
qs -p ~/NullRoot-Shell ipc call bar open                 # open the notch / island
qs -p ~/NullRoot-Shell ipc call shell reload             # reload the shell (Super + Ctrl + R)
qs -p ~/NullRoot-Shell ipc call momo ask "25 min focus"   # talk to Momo
qs -p ~/NullRoot-Shell ipc call notifications snooze Discord 60   # quiet one app (minutes or "tomorrow")
qs -p ~/NullRoot-Shell ipc call layouts set scroll       # the focused workspace scrolls (tile, scroll, float)
```

## Settings

Everything in **NullRoot Settings** applies instantly and is saved in
`~/.local/state/quickshell/by-shell/<id>/config.json` (widgets in `widgets.json`).

The pages are grouped the way you'd look for them:

| Section | Pages |
|---|---|
| **Look & feel** | Appearance, Wallpaper, Icons & cursor, Lock screen (and the login screen) |
| **Desktop** | Bar, Control centre, Widgets, Notifications, Windows, Companion |
| **Devices** | Display, Keyboard & mouse, Power & battery |
| **Apps** | Default apps, Web apps, Terminal, Accounts, Plugins |
| **System** | Language & region (with the weather place), System, About |

Each setting lives in one place only.

The *Windows* and *Keyboard & mouse* pages change Hyprland live through `hyprctl eval`.
Your `hyprland.lua` is never edited: the shell re-applies only the options you changed
each time it starts and after every `hyprctl reload`. *Forget changes* goes back to your
config file.

## Layout

```
shell.qml              entry point: loads every module, and the IPC targets (qs ipc call …)
VERSION  install.sh

config/                Config.qml (every preference Settings edits), Theme.qml (M3 colours, shape, motion)
components/            shared M3 pieces: Chip, IconButton, M3Switch, sliders, gauges, shapes,
                       NullLogo (the animated logo), ClaudePet (Bit)
services/              singletons that hold state and talk to the system: Ui, Wallpapers, Net,
                       Notifs, SysStats, LockState, Widgets, Momo, ClaudeWatch, Ports, …

modules/               everything you see, one folder each
  bar/                 the bar and its islands (modules/)
  island/              the notch and the dynamic island, Claude in the notch
  controlcenter/       quick toggles and its pages (Wi-Fi, Bluetooth, Android, Ports, …)
  launcher/ overview/ clipboard/ keybinds/ packages/ agents/
  notifications/ osd/ capture/ dictation/
  lock/ session/ screensaver/ welcome/
  wallpaper/           wallpaper dock and the theme intro
  widgets/             desktop widgets: Desktop.qml, Gallery.qml, faces/
  windows/             floating window bar
  companion/           Momo: the character, panel, dialogue, assets/
  settings/            the Settings window, pages/ and parts/

scripts/               helpers the shell runs (theme.py, nr-open, ports.py, claude_hook.py, …)
terminal/              prompt, bashrc / zshrc, kitty look, fastfetch greeting, setup.sh
plugins/template/      starter files for "New plugin" + the plugin guide
assets/                logo (svg, png, one-colour) and the README banner

system/                things that live outside the shell
  hyprland/            the lines to add to your hyprland.lua
  sddm/                the SDDM login theme (installed by scripts/sddm-install.sh)
  pam/                 password.conf for the lock screen (pam_unix only)
  applications/        nullroot-settings.desktop
```

`scripts/` and `terminal/` keep their paths on purpose: your `hyprland.lua`, `~/.bashrc`, kitty and
Claude settings point at them.

## If the lock screen ever crashes

Hyprland shows a red "lockdead" screen. Switch to a TTY (`Ctrl+Alt+F3`), log in and run:

```sh
hyprctl --instance 0 dispatch 'hl.dsp.exec_cmd("qs -p ~/NullRoot-Shell")'
```

Switch back (`Ctrl+Alt+F1`/`F2`); with `allow_session_lock_restore` set, the shell takes the
lock over again and you can unlock normally.

## Credits

Written from scratch. Design ideas were inspired by
[Lucid](https://github.com/Sn3akyy1/lucid) and
[hyprquickpaper](https://github.com/ujjalsigdel/hyprquickpaper); no code from either project is used.
Built on [Quickshell](https://quickshell.org), [Material Symbols](https://fonts.google.com/icons)
(Apache 2.0, installed via pacman) and [matugen](https://github.com/InioX/matugen).
Follows Google's Material 3 design guidelines.

Momo (art, sounds, dialogue and the companion idea) comes from
[Momo](https://github.com/Monkey-D-Drag0n/Momo) by the same author, relicensed here under MIT.

## License

MIT, see [LICENSE](LICENSE).

## Logo

<img src="assets/logo.svg" alt="NullRoot-Shell logo" width="96" align="left">

The NullRoot-Shell logo is the root prompt **`#`** with a cursor `_` waiting for you: a shell that's yours. It lives in `assets/`: `logo.svg`, `logo.png` (512 px), `logo-mono.svg` (one colour, `currentColor`) and `banner.png`. In the shell it's drawn live (`components/NullLogo.qml`) in your theme's colours: it builds itself stroke by stroke when Settings or the launcher opens, the cursor blinks, and it wiggles under the pointer. Click it in Settings → About to watch it again.
<br clear="left">

