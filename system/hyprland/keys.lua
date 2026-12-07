-- NullRoot-Shell keys. Loaded by nullroot.lua; they come before your own keys,
-- so a key here wins over the same key in your hyprland.lua.

local nr = NR_QS                  -- set by nullroot.lua

local mainMod = "SUPER"
hl.bind(mainMod .. " + A",      hl.dsp.exec_cmd(nr .. " ipc call launcher toggle"))
hl.bind(mainMod .. " + R",      hl.dsp.exec_cmd(nr .. " ipc call launcher toggle"))
hl.bind(mainMod .. " + CTRL + R", hl.dsp.exec_cmd(nr .. " ipc call shell reload"))  -- reload the shell
hl.bind(mainMod .. " + V",      hl.dsp.exec_cmd(nr .. " ipc call clipboard toggle"))   -- clipboard history
hl.bind(mainMod .. " + M",      hl.dsp.exec_cmd(nr .. " ipc call momo toggle"))        -- Momo, your companion
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd(nr .. " ipc call notifications toggle"))  -- notification panel
-- Volume keys, up to 100%, or 150% with Volume boost on (control centre → Sound;
-- the shell keeps the limit in ~/.cache/nullroot/volume-max)
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd('wpctl set-volume -l "$(cat "$HOME/.cache/nullroot/volume-max" 2>/dev/null || echo 1)" @DEFAULT_AUDIO_SINK@ 5%+'), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
-- Switch windows: hold Super, tap Tab, let go. It opens the overview on your previous
-- window and turns on the "nullroot-switch" keys below until you let go; the shell
-- turns them off again whenever the overview closes.
local function switcher(dir)
    return function()
        hl.exec_cmd(nr .. " ipc call overview switcher " .. dir)
        hl.dispatch(hl.dsp.submap("nullroot-switch"))
    end
end
hl.bind(mainMod .. " + TAB",         switcher(1))    -- switch windows: hold Super, tap Tab, let go
hl.bind(mainMod .. " + SHIFT + TAB", switcher(-1))   -- switch windows, backwards
hl.define_submap("nullroot-switch", function()
    local step = function(dir) return hl.dsp.exec_cmd(nr .. " ipc call overview step " .. dir) end
    local done = function(what) return function()
        hl.exec_cmd(nr .. " ipc call overview " .. what)
        hl.dispatch(hl.dsp.submap("reset"))
    end end
    hl.bind(mainMod .. " + TAB", step(1));  hl.bind(mainMod .. " + SHIFT + TAB", step(-1))
    -- letting go of Super goes to the picked window
    for _, k in ipairs({ "SUPER_L", "SUPER_R" }) do
        hl.bind(k, done("pick"), { release = true, ignore_mods = true })
    end
    hl.bind("ESCAPE", done("cancel"))
    -- arrows, Enter, typing and the mouse aren't bound here: they reach the overview
end)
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
hl.bind(mainMod .. " + grave", hl.dsp.exec_cmd(NR_HOME .. "/scripts/dropdown.sh"))  -- drop-down agent console
hl.bind(mainMod .. " + ALT + D", hl.dsp.exec_cmd(NR_HOME .. "/scripts/dictate.sh start"))                     -- dictation: hold and talk
hl.bind(mainMod .. " + ALT + D", hl.dsp.exec_cmd(NR_HOME .. "/scripts/dictate.sh stop"), { release = true })  -- … let go to type
-- more than one screen
hl.bind(mainMod .. " + CTRL + comma", hl.dsp.focus({ monitor = "-1" }))                 -- focus the previous screen
hl.bind(mainMod .. " + CTRL + period", hl.dsp.focus({ monitor = "+1" }))                -- focus the next screen
hl.bind(mainMod .. " + SHIFT + CTRL + comma", hl.dsp.window.move({ monitor = "-1" }))   -- window to the previous screen
hl.bind(mainMod .. " + SHIFT + CTRL + period", hl.dsp.window.move({ monitor = "+1" }))  -- window to the next screen
hl.bind(mainMod .. " + ALT + period", hl.dsp.workspace.move({ monitor = "+1" }))        -- this workspace to the next screen
hl.bind(mainMod .. " + L",      hl.dsp.exec_cmd(nr .. " ipc call lock lock"))
hl.bind(mainMod .. " + escape", hl.dsp.exec_cmd(nr .. " ipc call session toggle"))
-- Default apps (NullRoot Settings → Default apps decides which app each one starts)
local open = NR_HOME .. "/scripts/nr-open"
hl.bind(mainMod .. " + W",      hl.dsp.exec_cmd(open .. " terminal"))
hl.bind(mainMod .. " + Q",      hl.dsp.window.close())
hl.bind(mainMod .. " + F",      hl.dsp.window.fullscreen({ mode = "fullscreen" }))   -- full screen ↔ normal
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd(open .. " files"))
hl.bind(mainMod .. " + B",      hl.dsp.exec_cmd(open .. " browser"))
hl.bind(mainMod .. " + N",      hl.dsp.exec_cmd(open .. " editor"))
hl.bind(mainMod .. " + G",      hl.dsp.exec_cmd(open .. " ai"))
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(nr .. " ipc call brightness up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(nr .. " ipc call brightness down"), { locked = true, repeating = true })
