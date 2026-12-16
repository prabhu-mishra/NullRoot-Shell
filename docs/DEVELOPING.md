# Working on NullRoot-Shell

For people who want to change the shell, script it or write plugins.

## Run it from the source

An installed NullRoot lives in `~/.config/quickshell/nullroot` (a git checkout, so you can work in it directly). To work on a separate copy, clone it anywhere and run it with `qs -p <that folder>` instead of `qs -c nullroot`; the installer leaves a copy alone when your Hyprland config already starts it from its own folder.

```sh
qs -c nullroot        # hot-reloads when you edit files
qs log -c nullroot            # its log
```

## Scripting (IPC)

Everything can be done from a terminal or a script:

```sh
qs -c nullroot ipc show                          # list all targets
qs -c nullroot ipc call wallpaper set ~/pic.jpg
qs -c nullroot ipc call notifications dnd
qs -c nullroot ipc call bar style strip          # or: islands
qs -c nullroot ipc call settings open windows    # open Settings on a page
qs -c nullroot ipc call settings at windows "Blur strength"    # … at one setting
qs -c nullroot ipc call settings search blur     # … with something in the search
qs -c nullroot ipc call settings find blur       # only print what the search finds
qs -c nullroot ipc call controlcenter page wifi  # or: bluetooth
qs -c nullroot ipc call widgets edit             # arrange desktop widgets
qs -c nullroot ipc call widgets gallery time     # the add-widgets gallery on a category
qs -c nullroot ipc call mode toggle              # Normal <-> Developer mode
qs -c nullroot ipc call bar style notch          # bar type: islands, strip, notch, island
qs -c nullroot ipc call bar open                 # open the notch / island
qs -c nullroot ipc call shell reload             # reload the shell (Super + Ctrl + R)
qs -c nullroot ipc call momo ask "25 min focus"   # talk to Momo
qs -c nullroot ipc call notifications snooze Discord 60   # quiet one app (minutes or "tomorrow")
qs -c nullroot ipc call layouts set scroll       # the focused workspace scrolls (tile, scroll, float)
```

One more for scripts and demos: `ipc call widgets place clock analog 600 200` puts a widget on the desktop and prints its id; `widgets remove <id>` takes it off.

## Writing plugins

A plugin is a folder in `~/.config/nullroot/plugins/` with a `plugin.json` and one QML
file per part (`bar`, `desktop`, `controlCenter`, `launcher`, `daemon`, `settings`).
Plugins can use NullRoot's theme and components (`import qs.config`, `import qs.components`).

```sh
~/.config/quickshell/nullroot/scripts/plugin.py new "Pomodoro" bar cc settings   # working starter
~/.config/quickshell/nullroot/scripts/plugin.py install https://github.com/you/plugin
qs -c nullroot ipc call plugins enable pomodoro
```

Or do it all from **NullRoot Settings → Plugins**. The full guide is in
[`plugins/template/README.md`](../plugins/template/README.md).

To share one, add it to [NullRoot-Marketplace](https://github.com/prabhu-mishra/NullRoot-Marketplace#add-yours).

## Where settings are kept

Everything in **NullRoot Settings** applies instantly and is saved in
`~/.local/state/quickshell/by-shell/<id>/config.json` (widgets in `widgets.json`).

The pages are grouped the way you'd look for them:

| Section | Pages |
|---|---|
| **Look & feel** | Appearance, Wallpaper, Icons & cursor, Lock screen (and the login screen) |
| **Desktop** | Bar, Control centre, Widgets, Notifications, Windows, Companion |
| **Devices** | Display, Keyboard & mouse, Power & battery |
| **Apps** | Marketplace, Default apps, Web apps, Terminal, Accounts, Plugins |
| **System** | Language & region (with the weather place), System, About |

Each setting lives in one place only.

The *Windows* and *Keyboard & mouse* pages change Hyprland live through `hyprctl eval`.
Your `hyprland.lua` is never edited: the shell re-applies only the options you changed
each time it starts and after every `hyprctl reload`. *Forget changes* goes back to your
config file.

## The terminal setup

```sh
~/.config/quickshell/nullroot/terminal/setup.sh     # zsh, starship, plugins, Nerd Font; offers to make zsh your shell
```

Ideas borrowed (as fresh code) from Caelestia and illogical-impulse, made for zsh and bash
instead of fish: git abbreviations that expand on space (`gs` → `git status`), a transient
prompt that shrinks old prompts to `❯`, a fastfetch greeting, and wallpaper colours sent to
any terminal (foot, alacritty…), not just kitty. Choose the prompt style (Pills / Minimal /
your own) and toggles in **NullRoot Settings → Terminal**.

It adds one line to `~/.zshrc`, `~/.bashrc` and kitty's config, so your own settings stay
yours. The prompt lives in `terminal/starship.toml`; its colours are filled in from the
wallpaper into `~/.config/starship.toml` (an existing starship config of your own is left alone).

## Code layout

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
                       (sections, pages and search: services/SettingsIndex.qml. Rows you add are
                       searchable by themselves; give one a `find: "name | more words"` when its
                       title isn't plain text. scripts/settings_index.py --check lists what's missing)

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
