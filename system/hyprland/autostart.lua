-- NullRoot-Shell: start the shell with Hyprland, and what it needs from Hyprland.
-- Loaded by nullroot.lua.

local nr = NR_QS                  -- set by nullroot.lua

-- start the shell with Hyprland
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")   -- Qt apps take NullRoot colours

hl.on("hyprland.start", function ()
  hl.exec_cmd(NR_START or nr)
  hl.exec_cmd("command -v kdeconnectd >/dev/null && kdeconnectd")   -- phones (KDE Connect)
end)

-- lets a restarted shell take the lock screen back over if it ever crashes
hl.config({ misc = { allow_session_lock_restore = true } })
