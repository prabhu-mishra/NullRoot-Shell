-- NullRoot-Shell for Hyprland (0.55+ Lua config).
--
-- install.sh puts one line at the very top of ~/.config/hypr/hyprland.lua:
--   dofile(os.getenv("HOME") .. "/.config/quickshell/nullroot/system/hyprland/nullroot.lua")
-- NullRoot can live anywhere: this file works out where from its own path.
-- Delete that line to go back to your own setup; nothing else in your file is changed.
--
-- What it does:
--   * starts the shell (autostart.lua) and adds its keys (keys.lua), both next to this file
--   * NullRoot's keys win: if your config binds the same key later (Hyprland's
--     default config has SUPER + M = log out, SUPER + C = close…), yours is
--     skipped instead of both running. Everything else in your config stays.
--   * other notification apps (dunst, mako, swaync, fnott) aren't started, since
--     NullRoot shows notifications itself

if hl._nullroot then return end          -- loaded already (a reload, or a second line)
hl._nullroot = true

-- where NullRoot is, from this file's own path (…/system/hyprland/nullroot.lua)
local dir = debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)/[^/]*$")
NR_HOME = dir:gsub("/system/hyprland$", "")
-- installed as ~/.config/quickshell/nullroot: the short "qs -c nullroot" works
NR_QS = (NR_HOME == os.getenv("HOME") .. "/.config/quickshell/nullroot") and "qs -c nullroot" or ("qs -p " .. NR_HOME)

-- "SUPER + SHIFT + w" and "shift+super+W" are the same key
local alias = { MOD4 = "SUPER", WIN = "SUPER", LOGO = "SUPER", META = "SUPER", CONTROL = "CTRL",
                ESC = "ESCAPE", MOD1 = "ALT", RETURN = "ENTER" }
local function norm(keys, opts)
  local mods, key = {}, ""
  for part in tostring(keys):gmatch("[^+]+") do
    local p = part:gsub("^%s+", ""):gsub("%s+$", ""):upper()
    p = alias[p] or p
    if p == "SUPER" or p == "SHIFT" or p == "CTRL" or p == "ALT" then mods[#mods + 1] = p
    elseif p ~= "" then key = p end
  end
  table.sort(mods)
  local o = type(opts) == "table" and opts or {}
  return table.concat(mods, "+") .. "+" .. key .. (o.release and ":release" or "")
end

local taken = {}
local real_bind = hl.bind
-- stands in for a bind of yours that NullRoot took over, so lines like
-- `myBind:set_enabled(false)` in your config keep working
local skipped = setmetatable({}, { __index = function() return function() return false end end })

dofile(dir .. "/autostart.lua")            -- start the shell, and what it needs

-- NullRoot's own keys first; they claim their key
hl.bind = function(keys, d, opts)
  taken[norm(keys, opts)] = true
  return real_bind(keys, d, opts)
end
dofile(dir .. "/keys.lua")

-- from here on (the rest of your config): a key NullRoot uses is skipped
hl.bind = function(keys, d, opts)
  if taken[norm(keys, opts)] then return skipped end
  return real_bind(keys, d, opts)
end

-- don't start another notification app next to NullRoot's
local real_exec = hl.exec_cmd
local others = { dunst = true, mako = true, swaync = true, fnott = true, ["swaync-client"] = false }
hl.exec_cmd = function(cmd, ...)
  local first = tostring(cmd):match("^%s*([%w%-_./]+)")
  first = first and first:match("([^/]+)$")
  if first and others[first] then return end
  return real_exec(cmd, ...)
end
