# A NullRoot-Shell plugin

`plugin.json` says what this plugin adds. Delete the parts you don't need:

| key             | file            | appears in |
|-----------------|-----------------|------------|
| `bar`           | `Bar.qml`       | top bar, right side |
| `desktop`       | `Desktop.qml`   | desktop widgets (add it in edit mode) |
| `controlCenter` | `Tile.qml`      | control centre, under the quick toggles |
| `launcher`      | `{ "file": "Launcher.qml", "trigger": "!" }` | launcher, when the search starts with the trigger |
| `daemon`        | `Daemon.qml`    | runs in the background, no UI |
| `settings`      | `Settings.qml`  | NullRoot Settings → Plugins, under this plugin |

Other keys: `name`, `description`, `author`, `version`, `icon` (a
[Material Symbols](https://fonts.google.com/icons) name), `requires` (commands
the plugin needs, e.g. `["curl"]`; the manager warns when one is missing).

## The `plugin` object

Every part declares `property var plugin` and NullRoot fills it in:

- `plugin.get(key, fallback)` / `plugin.set(key, value)`: saved settings, shared by all parts
- `plugin.daemon`: the running Daemon.qml, to share state between parts
- `plugin.notify(title, body)`, `plugin.exec(["cmd", "arg"])`
- `plugin.notch(icon, title, sub, warn)`: a short message in the notch or island for 5 seconds (a notification when
  the notch is off or Do not disturb is on). Needs NullRoot 1.32 or newer;
  older ones don't have it, so check `if (plugin.notch)` first
- `plugin.openSettings()`: opens this plugin's panel in NullRoot Settings
- `plugin.id`, `plugin.name`, `plugin.icon`, `plugin.dir` (this folder)

## Using NullRoot's look

```qml
import qs.config        // Theme: colours from the wallpaper, radii, motion; Config
import qs.components    // Island, Chip, MaterialIcon, StyledText, IconButton, M3Switch…
import qs.services      // Battery, Net, SysStats, Notifs, Ui…
import qs.modules.controlcenter    // RoundToggle, BigTile
import qs.modules.settings.parts  // SettingGroup, SwitchRow, SliderRow…
```

## Popups from the bar

Use `BarPopup` (see `Bar.qml`): `BarPopup { id: pop; anchorItem: root; cardWidth: 340; cardHeight: … }`,
then `pop.open = !pop.open`. Esc or a click anywhere else closes it, as everywhere in NullRoot.
Don't use `PopupWindow` with `HyprlandFocusGrab`: those clicks no longer reach it. NullRoot closes
such a popup for you when a click on your island opened it, but the Marketplace doesn't take new ones.

After editing, press **Reload** in Settings → Plugins (or `qs -p ~/NullRoot-Shell ipc call plugins reload`).
If a part has a mistake, the plugin is marked "failed to load" and the details are in
`qs log -p ~/NullRoot-Shell`.
