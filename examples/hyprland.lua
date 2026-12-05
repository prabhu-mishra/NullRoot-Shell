-- NullRoot-Shell: add these to ~/.config/hypr/hyprland.lua (Hyprland 0.55+ Lua config)

local nr = "qs -p " .. os.getenv("HOME") .. "/NullRoot-Shell"

-- start the shell with Hyprland
hl.on("hyprland.start", function ()
  hl.exec_cmd(nr)
end)

-- lets a restarted shell take the lock screen back over if it ever crashes
hl.config({ misc = { allow_session_lock_restore = true } })

local mainMod = "SUPER"
hl.bind(mainMod .. " + R",      hl.dsp.exec_cmd(nr .. " ipc call launcher toggle"))
hl.bind(mainMod .. " + W",      hl.dsp.exec_cmd(nr .. " ipc call wallpaper toggle"))
hl.bind(mainMod .. " + A",      hl.dsp.exec_cmd(nr .. " ipc call controlcenter toggle"))
hl.bind(mainMod .. " + I",      hl.dsp.exec_cmd(nr .. " ipc call settings toggle"))
hl.bind(mainMod .. " + L",      hl.dsp.exec_cmd(nr .. " ipc call lock lock"))
hl.bind(mainMod .. " + escape", hl.dsp.exec_cmd(nr .. " ipc call session toggle"))
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(nr .. " ipc call brightness up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(nr .. " ipc call brightness down"), { locked = true, repeating = true })
