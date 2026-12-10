-- ~/.config/hypr/kurenai.lua
-- KURENAI: Hyprland appearance module (Hyprland >= 0.55, Lua config).
--
-- Appearance only. No binds, monitors, input or autostart live here (the one environment variable is the optional Qt one below).
-- Loaded as the LAST thing in hyprland.lua so these values win over earlier ones.
-- Each section is wrapped so one bad key cannot stop the rest of your config.

-- The look, in one line: ink and seal. A quiet charcoal desktop; the window you are in wears a vermilion frame (the seal),
-- the others step back (a faint dim, not see-through). Motion is short and settles without a wobble, like a brush lifting.
--
-- Knobs (edit the value, then `hyprctl reload`; `hyprctl configerrors` should print nothing):
local ENABLE_BLUR    = false  -- optional, costs GPU (hybrid Intel/NVIDIA laptop: leave off first)
local FLOAT_ACCENT   = true   -- floating windows get a teal frame so tiled vs floating reads at a glance
local DIM_INACTIVE   = true   -- other windows dim a little (8%) instead of turning translucent: text stays crisp, and it is cheaper
local ROUNDING_POWER = 2.0    -- 2 = round corners, the same as the shell's panels. 3 to 4 = squircle (softer), but then the
                              -- panels and the windows have slightly different corners
local LANTERN        = false  -- optional: a faint vermilion glow just inside the focused window (Hyprland 0.57 decoration:glow)

local function try(name, fn)
  local ok, err = pcall(fn)
  if not ok then print("[kurenai] section '" .. name .. "' failed: " .. tostring(err)) end
end

-- palette (Hyprland wants rgba(RRGGBBAA))
local c = {
  vermilion  = "rgba(F04436ff)",
  deep       = "rgba(B8281Eff)",
  raised     = "rgba(3A3535ff)",
  teal       = "rgba(70A6A0ff)",
  background = 0xff242424,
}

-- Wallpaper colours: kurenai-colors.lua is written by `kurenai-ctl theme-apply` (empty = built-in colours above).
-- A missing, broken or empty file simply leaves the defaults in place.
try("wallpaper colours", function()
  local conf = os.getenv("XDG_CONFIG_HOME")
  if not conf or conf == "" then conf = (os.getenv("HOME") or "") .. "/.config" end
  local f = loadfile(conf .. "/hypr/kurenai-colors.lua")
  if not f then return end
  local dyn = f()
  if type(dyn) ~= "table" then return end
  local function ok(v) return type(v) == "string" and v:match("^rgba%(%x%x%x%x%x%x%x%x%)$") ~= nil end
  if dyn.pinAccent ~= true then
    for _, k in ipairs({ "vermilion", "deep", "teal" }) do if ok(dyn[k]) then c[k] = dyn[k] end end
  end
  if ok(dyn.raised) then c.raised = dyn.raised end
  if type(dyn.background) == "number" then c.background = dyn.background end
end)

-- Qt app colours: `kurenai-ctl theme extra qt on` writes ~/.local/share/kurenai/qt-env ("qt6ct"). Qt reads its platform theme
-- from QT_QPA_PLATFORMTHEME, so it is set here, for apps started after this config is loaded. This is the one environment
-- variable this file sets; it is skipped if you already set the variable yourself, and absent without that file.
try("qt platform theme", function()
  if not hl.env then return end
  if (os.getenv("QT_QPA_PLATFORMTHEME") or "") ~= "" then return end
  local data = os.getenv("XDG_DATA_HOME")
  if not data or data == "" then data = (os.getenv("HOME") or "") .. "/.local/share" end
  local fh = io.open(data .. "/kurenai/qt-env", "r")
  if not fh then return end
  local v = (fh:read("*l") or ""):gsub("%s+", "")
  fh:close()
  if v == "qt6ct" or v == "qt5ct" then hl.env("QT_QPA_PLATFORMTHEME", v) end
end)

-- 1. Borders, gaps, rounding, shadow, dimming ---------------------------------
-- Sizes sit on the shell's 4 px grid (Theme.qml: s1 = 4, s2 = 8) and the corner radius is its rMd (10), so a window and a panel
-- beside it read as one family.
try("appearance", function()
  hl.config({
    general = {
      border_size = 2,
      gaps_in     = 4,
      gaps_out    = 8,
      col = {
        -- focus = vermilion (deepening toward one corner); unfocused = quiet raised surface
        active_border   = { colors = { c.vermilion, c.deep }, angle = 45 },
        inactive_border = c.raised,
      },
    },
    decoration = {
      rounding         = 10,
      rounding_power   = ROUNDING_POWER,
      active_opacity   = 1.0,
      -- other windows: a faint dim (see DIM_INACTIVE), not see-through. A translucent window also has to be blended with
      -- what is behind it on every frame; a dimmed one does not.
      inactive_opacity = DIM_INACTIVE and 1.0 or 0.96,
      dim_inactive     = DIM_INACTIVE,
      dim_strength     = 0.08,
      -- a soft, slightly lowered shadow in warm ink (not pure black) so the window sits on the desktop like paper on a table;
      -- the window you are not in casts a lighter one
      shadow = {
        enabled        = true,
        range          = 16,
        render_power   = 3,
        offset         = { 0, 4 },
        color          = 0x70120503,  -- 0xAARRGGBB
        color_inactive = 0x33000000,
      },
      blur = { enabled = ENABLE_BLUR },
    },
  })
end)

-- 1b. Optional "lantern": a faint vermilion glow just inside the focused window ----
-- decoration:glow exists in Hyprland 0.57 (it is not in older versions: you would see a line in `hyprctl configerrors`).
-- The colour is the shell's vermilion at about 19% strength, so it follows the wallpaper accent; other windows get none.
if LANTERN then
  try("lantern", function()
    local function with_alpha(col, aa) return (col:gsub("%x%x%)$", aa .. ")")) end
    hl.config({
      decoration = {
        glow = {
          enabled        = true,
          range          = 12,
          render_power   = 3,
          color          = with_alpha(c.vermilion, "30"),
          color_inactive = "rgba(00000000)",
        },
      },
    })
  end)
end

-- 2. Empty-desktop colour (no flash of the default background) ------------------
try("misc", function()
  hl.config({
    misc = {
      background_color      = c.background,
      disable_hyprland_logo = true,
    },
  })
end)

-- 3. Motion: short, arriving things ease out, leaving things ease in -----------------
-- Reduce motion (Settings, or `kurenai-conf set reduceMotion true`): read straight from the settings file; a missing or
-- unreadable file means normal animations. The shell's own fades follow the same switch.
local REDUCE_MOTION = false
pcall(function()
  local conf = os.getenv("XDG_CONFIG_HOME")
  if not conf or conf == "" then conf = (os.getenv("HOME") or "") .. "/.config" end
  local fh = io.open(conf .. "/kurenai/settings.json", "r")
  if not fh then return end
  local t = fh:read("*a") or ""
  fh:close()
  if t:match('"reduceMotion"%s*:%s*true') then REDUCE_MOTION = true end
end)

--
-- Three rules of this set:
--   * things ARRIVING ease out (fast start, long soft landing); things LEAVING ease in and are quicker than they came;
--   * windows that arrive or re-tile ride a spring that settles without a visible bounce;
--   * a state change (focus, dim, frame colour) is a short fade, never a movement.
-- Speed is in deciseconds for a bezier (2.2 = about 220 ms). A spring ignores `speed` (its own physics decide when it stops:
-- kurenaiSettle in about a quarter of a second, kurenaiGlide in about a third).
--
-- Why not Hyprland's stock "easy" spring from the default config? Older copies of it use mass = 3 with damping about 24: that is
-- an under-damped spring (it overshoots about 20% and takes close to a second to stop), which is what makes windows feel floaty.
-- The two springs here use mass = 1 and overshoot by under 1%.
--
-- hl.config / hl.curve / hl.animation report a mistake to `hyprctl configerrors` and carry on; they do not stop the file.
try("animations", function()
  if REDUCE_MOTION then
    hl.config({ animations = { enabled = false } })
    return
  end
  hl.config({ animations = { enabled = true } })   -- explicit, so a reload after switching Reduce motion off turns them back on

  -- curves
  hl.curve("kurenaiOut",  { type = "bezier", points = { {0.16, 1.0},  {0.30, 1.0} } })   -- arriving
  hl.curve("kurenaiSoft", { type = "bezier", points = { {0.25, 0.10}, {0.25, 1.0} } })   -- a state changing
  hl.curve("kurenaiIn",   { type = "bezier", points = { {0.32, 0.0},  {0.67, 0.0} } })   -- leaving

  -- Springs. Hyprland 0.57 reads `damping`; older 0.55 / 0.56 only know the old spelling `dampening`. Both are given, the one
  -- a version does not use is ignored.
  hl.curve("kurenaiSettle", { type = "spring", mass = 1, stiffness = 320, damping = 30, dampening = 30 })  -- a window arriving
  hl.curve("kurenaiGlide",  { type = "spring", mass = 1, stiffness = 360, damping = 38, dampening = 38 })  -- re-tiling, resizing

  -- anything not listed below inherits from `global`
  hl.animation({ leaf = "global",        enabled = true, speed = 2.2, bezier = "kurenaiOut" })

  -- windows: arrive with a small grow-in, leave a little faster, glide when the layout changes
  hl.animation({ leaf = "windowsIn",     enabled = true, speed = 2.2, spring = "kurenaiSettle", style = "popin 92%" })
  hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.5, bezier = "kurenaiIn",     style = "popin 96%" })
  hl.animation({ leaf = "windowsMove",   enabled = true, speed = 2.2, spring = "kurenaiGlide" })

  -- opacity: focus changing, dimming, shadow and glow follow it
  hl.animation({ leaf = "fade",          enabled = true, speed = 1.8, bezier = "kurenaiSoft" })
  hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.8, bezier = "kurenaiOut" })
  hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.3, bezier = "kurenaiIn" })
  hl.animation({ leaf = "fadeSwitch",    enabled = true, speed = 1.6, bezier = "kurenaiSoft" })
  hl.animation({ leaf = "fadeShadow",    enabled = true, speed = 1.6, bezier = "kurenaiSoft" })
  hl.animation({ leaf = "fadeGlow",      enabled = true, speed = 1.6, bezier = "kurenaiSoft" })
  hl.animation({ leaf = "fadeDim",       enabled = true, speed = 2.0, bezier = "kurenaiSoft" })
  hl.animation({ leaf = "fadePopups",    enabled = true, speed = 1.2, bezier = "kurenaiOut" })

  -- the frame changing colour when focus moves
  hl.animation({ leaf = "border",        enabled = true, speed = 1.8, bezier = "kurenaiSoft" })

  -- the shell's own surfaces (bar, panels, notifications) and menus
  hl.animation({ leaf = "layersIn",      enabled = true, speed = 1.8, bezier = "kurenaiOut",    style = "fade" })
  hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.3, bezier = "kurenaiIn",     style = "fade" })

  -- workspaces slide a little and fade, so the eye follows the move without a whole-screen swipe
  hl.animation({ leaf = "workspaces",    enabled = true, speed = 2.4, bezier = "kurenaiOut",    style = "slidefade 10%" })
  hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 2.4, bezier = "kurenaiOut", style = "slidefadevert 12%" })

  hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 3.0, bezier = "kurenaiOut" })
end)

-- 4. Floating windows: teal frame ------------------------------------------------
-- `border_color` is a documented window-rule effect (wiki.hypr.land, Window Rules, 0.56).
-- If it ever errors you will see "[kurenai] section 'floating' failed" and nothing else breaks.
if FLOAT_ACCENT then
  try("floating", function()
    hl.window_rule({
      name         = "kurenai-floating-frame",
      match        = { float = true },
      border_color = c.teal,
    })
  end)
end

-- 5. Optional blur for KURENAI shell surfaces (off by default) ------------------
-- NOTE: `ignore_alpha` as a layer-rule effect is carried over from the hyprlang layerrule docs.
if ENABLE_BLUR then
  try("blur", function()
    hl.config({ decoration = { blur = { size = 4, passes = 2, noise = 0.02 } } })
    hl.layer_rule({ match = { namespace = "kurenai-.*" }, blur = true, ignore_alpha = 0.2 })
  end)
end
