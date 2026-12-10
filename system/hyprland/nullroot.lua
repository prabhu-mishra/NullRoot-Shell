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
-- starting the shell: at the size from Settings → Display → NullRoot size (a Qt
-- scale factor for the shell alone; it keeps it from the apps it opens)
local function nr_size()
  local state = os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")
  local f = io.open(state .. "/nullroot/shell-size", "r")
  local v = f and tonumber(f:read("*l") or "")
  if f then f:close() end
  return (v and v >= 0.5 and v <= 2 and v ~= 1) and v or nil
end
NR_START = nr_size() and ("env QT_SCALE_FACTOR=" .. nr_size() .. " " .. NR_QS) or NR_QS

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

-- The screen right after you log in, before the shell is up (a few seconds): not
-- Hyprland's logo / anime wallpaper, but your theme's background colour, which the
-- shell saves in ~/.cache/nullroot/background. The wallpaper then fades in over it.
local function nr_background()
  local f = io.open(os.getenv("HOME") .. "/.cache/nullroot/background", "r")
  local c = f and f:read("*l")
  if f then f:close() end
  return (c and c:match("^rgb%(%x%x%x%x%x%x%)$")) and c or "rgb(111111)"
end
hl.config({ misc = { disable_hyprland_logo = true, disable_splash_rendering = true,
                     force_default_wallpaper = 0, background_color = nr_background() } })
-- …and your config can't turn the logo wallpaper back on underneath NullRoot's
local nr_bg_keys = { disable_hyprland_logo = true, disable_splash_rendering = true,
                     force_default_wallpaper = true, background_color = true }
local real_config = hl.config
hl.config = function(t, ...)
  if type(t) == "table" and type(t.misc) == "table" then
    local misc = {}
    for k, v in pairs(t.misc) do if not nr_bg_keys[k] then misc[k] = v end end
    local copy = {}
    for k, v in pairs(t) do copy[k] = v end
    copy.misc = misc
    t = copy
  end
  return real_config(t, ...)
end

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
