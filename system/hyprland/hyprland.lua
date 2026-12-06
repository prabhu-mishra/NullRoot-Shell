-- NullRoot-Shell: add these to ~/.config/hypr/hyprland.lua (Hyprland 0.55+ Lua config)

local nr = "qs -p " .. os.getenv("HOME") .. "/NullRoot-Shell"

-- start the shell with Hyprland
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")   -- Qt apps take NullRoot colours

hl.on("hyprland.start", function ()
  hl.exec_cmd(nr)
  hl.exec_cmd("command -v kdeconnectd >/dev/null && kdeconnectd")   -- phones (KDE Connect)
end)

-- lets a restarted shell take the lock screen back over if it ever crashes
hl.config({ misc = { allow_session_lock_restore = true } })

local mainMod = "SUPER"
hl.bind(mainMod .. " + A",      hl.dsp.exec_cmd(nr .. " ipc call launcher toggle"))
hl.bind(mainMod .. " + R",      hl.dsp.exec_cmd(nr .. " ipc call launcher toggle"))
hl.bind(mainMod .. " + CTRL + R", hl.dsp.exec_cmd(nr .. " ipc call shell reload"))  -- reload the shell
hl.bind(mainMod .. " + V",      hl.dsp.exec_cmd(nr .. " ipc call clipboard toggle"))   -- clipboard history
hl.bind(mainMod .. " + M",      hl.dsp.exec_cmd(nr .. " ipc call momo toggle"))        -- Momo, your companion
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd(nr .. " ipc call notifications toggle"))  -- notification panel
hl.bind(mainMod .. " + TAB",    hl.dsp.exec_cmd(nr .. " ipc call overview toggle"))    -- workspace overview
hl.bind("Print",                hl.dsp.exec_cmd(nr .. " ipc call capture toggle"))     -- capture bar
hl.bind("SHIFT + Print",        hl.dsp.exec_cmd(nr .. " ipc call capture region"))     -- region screenshot now
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd(nr .. " ipc call capture record"))  -- record an area / stop
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd(nr .. " ipc call wallpaper toggle"))
hl.bind(mainMod .. " + C",      hl.dsp.exec_cmd(nr .. " ipc call controlcenter toggle"))
hl.bind(mainMod .. " + I",      hl.dsp.exec_cmd(nr .. " ipc call settings toggle"))
hl.bind(mainMod .. " + K",      hl.dsp.exec_cmd(nr .. " ipc call keybinds toggle"))      -- keyboard shortcuts
hl.bind(mainMod .. " + SHIFT + I", hl.dsp.exec_cmd(nr .. " ipc call packages toggle"))  -- install / remove apps
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.exec_cmd(nr .. " ipc call layouts cycle"))     -- workspace layout: tiling → scrolling → floating
hl.bind(mainMod .. " + ALT + L", hl.dsp.exec_cmd(nr .. " ipc call layouts back"))        -- workspace layout, the other way
hl.bind(mainMod .. " + ALT + M", hl.dsp.exec_cmd(nr .. " ipc call windows minimize"))   -- minimize the window
hl.bind(mainMod .. " + SHIFT + ALT + M", hl.dsp.exec_cmd(nr .. " ipc call windows restore")) -- bring the last minimized back
hl.bind(mainMod .. " + CTRL + X", hl.dsp.exec_cmd(nr .. " ipc call agents toggle"))      -- coding agents
hl.bind(mainMod .. " + grave", hl.dsp.exec_cmd(os.getenv("HOME") .. "/NullRoot-Shell/scripts/dropdown.sh"))  -- drop-down agent console
hl.bind(mainMod .. " + ALT + D", hl.dsp.exec_cmd(os.getenv("HOME") .. "/NullRoot-Shell/scripts/dictate.sh start"))                     -- dictation: hold and talk
hl.bind(mainMod .. " + ALT + D", hl.dsp.exec_cmd(os.getenv("HOME") .. "/NullRoot-Shell/scripts/dictate.sh stop"), { release = true })  -- … let go to type
-- more than one screen
hl.bind(mainMod .. " + CTRL + comma", hl.dsp.focus({ monitor = "-1" }))                 -- focus the previous screen
hl.bind(mainMod .. " + CTRL + period", hl.dsp.focus({ monitor = "+1" }))                -- focus the next screen
hl.bind(mainMod .. " + SHIFT + CTRL + comma", hl.dsp.window.move({ monitor = "-1" }))   -- window to the previous screen
hl.bind(mainMod .. " + SHIFT + CTRL + period", hl.dsp.window.move({ monitor = "+1" }))  -- window to the next screen
hl.bind(mainMod .. " + ALT + period", hl.dsp.workspace.move({ monitor = "+1" }))        -- this workspace to the next screen
hl.bind(mainMod .. " + L",      hl.dsp.exec_cmd(nr .. " ipc call lock lock"))
hl.bind(mainMod .. " + escape", hl.dsp.exec_cmd(nr .. " ipc call session toggle"))
-- Default apps (NullRoot Settings → Default apps decides which app each one starts)
local open = os.getenv("HOME") .. "/NullRoot-Shell/scripts/nr-open"
hl.bind(mainMod .. " + W",      hl.dsp.exec_cmd(open .. " terminal"))
hl.bind(mainMod .. " + Q",      hl.dsp.window.close())
hl.bind(mainMod .. " + F",      hl.dsp.window.fullscreen({ mode = "fullscreen" }))   -- full screen ↔ normal
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd(open .. " files"))
hl.bind(mainMod .. " + B",      hl.dsp.exec_cmd(open .. " browser"))
hl.bind(mainMod .. " + N",      hl.dsp.exec_cmd(open .. " editor"))
hl.bind(mainMod .. " + G",      hl.dsp.exec_cmd(open .. " ai"))
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(nr .. " ipc call brightness up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(nr .. " ipc call brightness down"), { locked = true, repeating = true })
