<p align="center"><img src="assets/banner.png" alt="NullRoot-Shell" width="100%"></p>

# NullRoot-Shell

**A complete desktop for Hyprland that looks and moves like Material 3 Expressive.**
Bar, launcher, control centre, notifications, lock screen, desktop widgets and a Settings app,
all in one, all in the colours of your wallpaper.

<!-- showcase video -->
<p align="center"><a href="https://github.com/prabhu-mishra/NullRoot-Shell/releases/tag/v1.18.2"><img src="assets/showcase.webp" alt="NullRoot-Shell in action" width="85%"></a></p>
<p align="center"><a href="https://github.com/prabhu-mishra/NullRoot-Shell/releases/tag/v1.18.2"><b>▶ Watch the full tour (2:51)</b></a></p>

## Why NullRoot

- **Your wallpaper sets the colours.** Change it and the shell, terminal, window borders and your apps (GTK, Qt, Firefox, VS Code, Discord, Spotify) follow.
- **Set up from one Settings app.** No config files to edit: bar, widgets, gaps, blur, keyboard, screens, default apps, accounts. Changes show right away.
- **Starts small.** Extra themes, wallpapers, plugins and widgets come from the [Marketplace](#make-it-yours) when you want them.
- **Things you'd normally install separately:** notifications, lock screen, login screen, screenshots, clipboard, wallpaper picker, app store, phone sync, screensaver.
- **Momo**, a small companion who reminds you of things, runs timers and answers in Hinglish or English. She stays out of the way until you need her.

## Install

You need **Arch Linux** (or an Arch-based distro) and **Hyprland 0.57 or newer** with a Lua config (`hyprland.lua`).

```sh
git clone https://github.com/prabhu-mishra/NullRoot-Shell ~/NullRoot-Shell
~/NullRoot-Shell/install.sh
```

The installer gets everything NullRoot needs (Quickshell, fonts, colour tools) and adds NullRoot Settings to your apps. Then:

1. **Add NullRoot to Hyprland.** Copy the lines from [`system/hyprland/hyprland.lua`](system/hyprland/hyprland.lua) into your `~/.config/hypr/hyprland.lua`. They start the shell and add the keyboard shortcuts.
2. **Turn off your old notification app,** because NullRoot shows notifications itself. For dunst: `systemctl --user mask --now dunst` (mako: `pkill mako`, and remove it from your autostart).
3. **Log out and back in.** A short welcome tour opens the first time.

**Optional:** a nicer terminal (zsh with a coloured prompt, autosuggestions, a fastfetch greeting):

```sh
~/NullRoot-Shell/terminal/setup.sh
```

## Your first five minutes

| Do this | Keys |
|---|---|
| Open an app: start typing its name | `SUPER + A` |
| Pick a wallpaper; the colours change with it | `SUPER + SHIFT + W` |
| Open Settings: try **Appearance → Themes** | `SUPER + I` |
| Add widgets: right-click the desktop → **Add widgets** | right-click |
| Wi-Fi, Bluetooth, volume, dark mode | `SUPER + C` |
| See every shortcut | `SUPER + K` |
| Say hi to Momo | `SUPER + M` |

Put your own wallpapers in `~/Pictures/Wallpapers`. Pictures and videos (live wallpapers) both work, and new files show up right away.

## What's inside

**Look**
- Four bar styles: floating islands, a full strip, a notch, or a floating island pill. The notch opens into the whole bar and grows to show volume, music and charging.
- Ready-made themes, plus Nord, Gruvbox, Catppuccin, Dracula, Tokyo Night and more as colour sets.
- Icon and cursor themes with previews, light and dark, fonts, corner rounding and animation speed.

**Desktop**
- 25 desktop widgets in many looks: clocks, calendar, weather, music, system, to-do, timer, photo frame, lyrics, visualiser and more. Drag them from a gallery onto the desktop.
- Widgets on the lock screen too, and a matching login screen.
- Notifications that stack per app, snooze, show "copy code" and "open link" buttons, and let you reply where the app allows it.

**Every day**
- A launcher that also does maths, clipboard history (`SUPER + V`), and an app store for the Arch repos and the AUR.
- Screenshots and screen recording, with a quick card to edit, copy or send to your phone.
- Weather that finds your city by itself, world clocks, night light and a screensaver.
- Your phone through KDE Connect (battery, find it, send files, notifications), and Android phones over ADB.
- Workspaces that tile, scroll or float. Floating windows get a small titlebar.

**For developers**
- Developer mode turns off animations and blur in one click, so your IDE and emulator get the speed.
- See your dev servers and their ports, open them on your phone with a QR code, and free a busy port.
- Claude Code permission requests appear in the notch, where you can allow or deny them without switching to the terminal.
- A drop-down agent console, and one list for Claude Code, Codex, Gemini CLI and others.

Every feature in detail: [docs/FEATURES.md](docs/FEATURES.md).

## Make it yours

- **Settings** (`SUPER + I`): everything is here, grouped as *Look & feel*, *Desktop*, *Devices*, *Apps* and *System*.
- **Marketplace** (Settings → Marketplace): install extra themes, wallpapers, plugins and widgets in one click, and remove them the same way. They come from [NullRoot-Marketplace](https://github.com/prabhu-mishra/NullRoot-Marketplace), where you can share your own too. Plugins and widgets run code, so install only ones you trust; NullRoot asks once more before installing one.
- **Themes from anywhere:** paste a theme's git link in Settings → Appearance.

## Keyboard shortcuts

| Keys | Action |
|---|---|
| `SUPER + A` | Launcher |
| `SUPER + W` | Terminal |
| `SUPER + Q` | Close window |
| `SUPER + F` | Full screen on / off |
| `SUPER + C` | Control centre |
| `SUPER + I` | Settings |
| `SUPER + SHIFT + W` | Wallpapers |
| `SUPER + K` | Every shortcut, searchable |
| `SUPER + SHIFT + I` | Install or remove apps |
| `SUPER + M` | Momo |
| `SUPER + SHIFT + N` | Notifications |
| `SUPER + V` | Clipboard history |
| `SUPER + SHIFT + L` | Workspace layout: tile, scroll, float |
| `SUPER + L` | Lock |
| `SUPER + Esc` | Power menu |
| `SUPER + ALT + D` (hold) | Dictation: talk, and the words are typed |

In panels: arrow keys to move, `Enter` to pick, `Esc` to close.

## Updating

Settings → System → **NullRoot updates** checks and updates in one click, and restarts the shell safely. Or from a terminal:

```sh
~/NullRoot-Shell/scripts/selfupdate.sh apply
```

## What goes online

NullRoot works offline. These connect only when you use them:

- **Weather:** your city's coordinates go to [Open-Meteo](https://open-meteo.com). To find your city by itself, your internet address goes to ipwho.is (or geojs.io). Turn that off in Settings → Language & region and type a city instead.
- **Marketplace, updates:** GitHub.
- **Lyrics widget:** lrclib.net.
- **Momo's AI chat:** only if you add an AI provider in Settings → Companion. It's off by default.

Nothing else is sent anywhere, and there is no tracking.

## If something goes wrong

- **Restart the shell:** `SUPER + CTRL + R`, or run `qs -p ~/NullRoot-Shell` in a terminal to see its messages.
- **No NullRoot notifications (or they look different):** another notification app is still running. See step 2 of Install.
- **New icon theme only half applied:** press *Restart NullRoot* on the Icons & cursor page.
- **Weather shows the wrong city:** you're probably on a VPN. Pick your city in Settings → Language & region.
- **The lock screen crashed (red screen):** press `Ctrl + Alt + F3`, log in, and run:

  ```sh
  hyprctl --instance 0 dispatch 'hl.dsp.exec_cmd("qs -p ~/NullRoot-Shell")'
  ```

  Then go back with `Ctrl + Alt + F1` (or `F2`) and unlock as usual.

Still stuck? [Open an issue](https://github.com/prabhu-mishra/NullRoot-Shell/issues) with what you did and what you saw.

## Uninstall

1. Remove the NullRoot lines from `~/.config/hypr/hyprland.lua` and log out.
2. If you ran the terminal setup, remove the one NullRoot line from `~/.zshrc`, `~/.bashrc` and `~/.config/kitty/kitty.conf`.
3. Delete `~/NullRoot-Shell`, `~/.config/nullroot` and `~/.local/state/quickshell`.
4. Bring your old notification app back (for example `systemctl --user unmask dunst`).

## For developers

Scripting NullRoot from the terminal, writing plugins, and how the code is laid out: [docs/DEVELOPING.md](docs/DEVELOPING.md).

## Credits

Written from scratch. Design ideas were inspired by
[Lucid](https://github.com/Sn3akyy1/lucid) and
[hyprquickpaper](https://github.com/ujjalsigdel/hyprquickpaper); no code from either project is used.
Built on [Quickshell](https://quickshell.org), [Material Symbols](https://fonts.google.com/icons)
and [matugen](https://github.com/InioX/matugen), following Google's Material 3 guidelines.
Momo (art, sounds, dialogue) comes from [Momo](https://github.com/Monkey-D-Drag0n/Momo) by the same author, relicensed here under MIT.

The logo is the root prompt **`#`** with a cursor `_` waiting for you: a shell that's yours.

## License

MIT, see [LICENSE](LICENSE).
