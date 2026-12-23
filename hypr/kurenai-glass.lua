-- ~/.config/hypr/kurenai-glass.lua
-- Optional "liquid glass" look for Hyprland through the hyprglass plugin (https://github.com/hyprnux/hyprglass).
-- OPT-IN: `kurenai-ctl enable-glass` (undo: `kurenai-ctl disable-glass`).
--
-- This one file does two jobs, in this order:
--   1. LOADS the plugin, AFTER Hyprland is up (LOADER = "start", the default). `hyprland.start` fires once per session when the
--      compositor is ready; then ~/.local/bin/kurenai-glass-start does what you did by hand (`hyprpm reload -n`) and re-reads the
--      config so the settings below apply. Loading a plugin WHILE the config is read makes Hyprland read the config a second
--      time before it is ready, and hyprglass lists "Hyprland never finishes starting" as a known problem of that route: that is
--      what froze the first version of this file (LOADER = "config" is that old route, kept only as an opt-in).
--      The script also keeps a safety stamp: if a start with glass never gets 30 s in (freeze, crash), the NEXT start switches
--      glass OFF by itself and says so. Back on with: kurenai-ctl glass-reset.
--   2. CONFIGURES it. Every key below is one hyprglass documents; `hyprctl configerrors` lists any it rejects.
--
-- Do not ALSO run `hyprpm reload` from your own autostart: a second copy is refused ("Paused: already loaded").
-- If the plugin is missing or anything here fails, you only lose the glass: the rest of your config is untouched.

-- ---- the two knobs ------------------------------------------------------------------------------------------------
local PROFILE = "full"    -- "full": refraction, bevel, grain, glass on the shell.   "lite": lighter on the GPU (hybrid laptop).
local LOADER  = "start"   -- "start": load after Hyprland is ready (safe default).  "none": you load it yourself (hyprpm reload).
                          -- "config": hl.plugin.load while the config is read. Documented by the plugin, but it can stop
                          --           Hyprland from finishing its start. Only if you know why you want it.
local SO      = nil       -- LOADER "config" only: full path to hyprglass.so, e.g. "/home/you/hyprglass/hyprglass.so"
-- Optional designs from kurenai-glass-designs.lua (docs/GLASS.md, "Designs"): "shizuku", "kiri", "sumi", "urushi".
-- nil / the defaults below keep the look exactly as it was before the designs existed.
local WINDOW_PRESET = nil              -- the preset windows get by default. nil = "clear" (yours from before)
local PANEL_PRESET  = "kurenai-panel"  -- the preset the bar and the shell panels get. Try "kiri" or "sumi" here.

-- ---- 0. the safety switch -------------------------------------------------------------------------------------------
-- kurenai-glass-start writes this file when the previous start with glass did not finish; `kurenai-ctl glass-reset` removes it.
local STATE = (os.getenv("XDG_STATE_HOME") or "") ~= "" and os.getenv("XDG_STATE_HOME") or ((os.getenv("HOME") or "") .. "/.local/state")
local OFF   = STATE .. "/kurenai/glass.disabled"
do
  local f = io.open(OFF, "r")
  if f then
    f:close()
    print("[kurenai] glass is OFF: the last start with glass did not finish. See `kurenai-ctl glass-status`; `kurenai-ctl glass-reset` to try again.")
    return
  end
end

-- ---- 1. load the plugin ---------------------------------------------------------------------------------------------
local function readable(p)
  local f = io.open(p, "r")
  if f then f:close() return true end
  return false
end

local function find_so()
  local c = {}
  if SO and SO ~= "" then c[#c + 1] = SO end
  local env = os.getenv("KURENAI_HYPRGLASS_SO")
  if env and env ~= "" then c[#c + 1] = env end
  local user = os.getenv("USER") or os.getenv("LOGNAME")
  if user and user ~= "" then
    -- hyprpm names the folder after the repository name in hyprglass' hyprpm.toml ("HyprGlass")
    c[#c + 1] = "/var/cache/hyprpm/" .. user .. "/HyprGlass/hyprglass.so"
    c[#c + 1] = "/var/cache/hyprpm/" .. user .. "/hyprglass/hyprglass.so"
  end
  local home = os.getenv("HOME") or ""
  c[#c + 1] = home .. "/.local/share/hyprglass/hyprglass.so"      -- a manual build or a downloaded release, copied here
  for _, p in ipairs(c) do if readable(p) then return p end end
  return nil
end

if LOADER == "start" then
  -- once per session, when Hyprland is ready (not on every `hyprctl reload`); the script does the loading and the safety stamp
  hl.on("hyprland.start", function()
    hl.exec_cmd("$HOME/.local/bin/kurenai-glass-start")
  end)
elseif LOADER == "config" and hl.plugin and hl.plugin.load and not hl.plugin.hyprglass then
  local so = find_so()
  if not so then
    print("[kurenai] hyprglass.so not found. Install it once: hyprpm add https://github.com/hyprnux/hyprglass && hyprpm enable hyprglass  (see: kurenai-ctl glass-status)")
  else
    local ok, err = pcall(hl.plugin.load, so)
    if not ok then print("[kurenai] hyprglass could not be loaded from " .. so .. ": " .. tostring(err)) end
  end
end

-- ---- 2. configure it -------------------------------------------------------------------------------------------------
-- hl.plugin.hyprglass exists only once the plugin is loaded (and not "paused" by a Hyprland version mismatch).
if not (hl.plugin and hl.plugin.hyprglass) then return end
local hg   = hl.plugin.hyprglass
local lite = (PROFILE == "lite")

-- Colours are 0xRRGGBBAA (alpha LAST, unlike Hyprland's own 0xAARRGGBB). KURENAI: charcoal glass, bone-coloured edge light.
hg.config({
  default_theme  = "dark",
  default_preset = WINDOW_PRESET or "clear",

  tint_color = 0x24242438,                       -- charcoal #242424 at ~22% strength (raise the last two digits for more tint)
  brightness = 0.9,
  dark  = { brightness = 0.82 },
  light = { adaptive_boost = 0.5 },

  -- finish: a fine grain and a thin bone-coloured edge line. Both off in the lite profile.
  noise_strength = lite and 0.0 or 0.06,
  bevel_strength = lite and 0.0 or 0.30,
  bevel_size     = 2,
  bevel_color    = 0xF4E8BEA0,

  -- cost control
  blur_iterations      = lite and 2 or 3,
  refraction_strength  = lite and 0.2 or 0.5,
  chromatic_aberration = lite and 0.0 or 0.3,

  windows = { live_resample_fps = lite and 15 or 30 },

  -- the shell's own surfaces (bar, panels, notifications). They only show glass where they are translucent:
  -- kurenai-conf set glassOpacity 70   (100 = solid, the default)
  layers = {
    enabled           = not lite,
    mask_threshold    = 0.15,
    live_resample_fps = 20,
  },
})

-- Presets. "clear" is yours from before (it extends the built-in one), "contrasted" too; "kurenai-panel" is new.
hg.preset("clear", {
  glass_opacity = 0.9,
  blur_strength = 1.0,
  dark  = { brightness = 0.7 },
  light = { brightness = 1.2 },
})

hg.preset("contrasted", {
  inherits = "high_contrast",
  contrast = 1.2,
  adaptive_dim = 1.5,
  dark = { tint_color = 0x02142aa9 },
})

hg.preset("kurenai-panel", {                       -- calmer than windows: text sits on these
  inherits = "subtle",
  blur_strength = 1.6,
  glass_opacity = 0.95,
  dark = { brightness = 0.8 },
})

-- The four designs (shizuku, kiri, sumi, urushi). They only REGISTER presets; nothing uses one until you set
-- WINDOW_PRESET / PANEL_PRESET above or tag a window. A problem inside that file costs you the designs, not the start.
local okd, errd = pcall(function() require("kurenai-glass-designs")(hg) end)
if not okd then print("[kurenai] glass designs not loaded: " .. tostring(errd)) end

-- Layer namespaces are matched EXACTLY (they are the names the shell gives its surfaces; `hyprctl layers` lists them).
-- Listing one switches glass on for it and OFF for every layer you do not list.
if not lite then
  -- the bar is one full-width strip: glass where it is visible
  hg.layer("kurenai-bar", { preset = PANEL_PRESET, mask_mode = "alpha" })

  -- panels live inside a full-screen transparent layer: "contour" gives the CARD its own edge, not the whole screen
  for _, ns in ipairs({
    "kurenai-quick-settings", "kurenai-notification-center", "kurenai-calendar", "kurenai-media",
    "kurenai-clipboard", "kurenai-launcher", "kurenai-power", "kurenai-shortcuts", "kurenai-sysmon",
    "kurenai-notifications", "kurenai-camera-panel",
  }) do
    hg.layer(ns, { preset = PANEL_PRESET, mask_mode = "contour" })
  end

  -- the volume / brightness pill is small and brief: no glass (saves a blur pass every time it appears)
  hg.layer("kurenai-osd", { exclude = true })
end

-- Per-window tags (hyprglass documents these). Video and fullscreen: no glass, nothing to see through anyway.
hl.window_rule({ match = { class = "mpv" },        tag = "+hyprglass_disabled" })
hl.window_rule({ match = { fullscreen = true },    tag = "+hyprglass_disabled" })
