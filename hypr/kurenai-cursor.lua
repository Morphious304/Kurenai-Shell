-- ~/.config/hypr/kurenai-cursor.lua
-- Makes the KURENAI "Sumi" cursor (ink-brush arrow, bone edge, red hanko seal) the cursor of this session.
-- OPT-IN: `kurenai-ctl enable-cursor [SIZE]` adds the ONE hook line that loads this file (undo: `kurenai-ctl disable-cursor`).
--
-- What it does, and nothing else:
--   * sets the four environment variables every cursor-aware program reads
--       XCURSOR_THEME / XCURSOR_SIZE      Xcursor: XWayland apps, GTK, Qt, Electron, Firefox ...
--       HYPRCURSOR_THEME / HYPRCURSOR_SIZE  hyprcursor: Hyprland itself (vector cursor, sharp at any scale)
--   * after Hyprland has started, runs `hyprctl setcursor` so the compositor uses the theme straight away.
-- Hyprland also copies the cursor theme and size into GTK's settings by itself (cursor:sync_gsettings_theme, on by default);
-- this file does not touch gsettings.
--
-- The theme is the folder ~/.local/share/icons/Kurenai (both formats in one folder). With wallpaper colours on, the shell
-- recolours it whenever the wallpaper changes (kurenai-ctl theme extra cursor on|off). The size lives in
-- ~/.local/share/kurenai/cursor.size (kurenai-ctl enable-cursor 32 changes it); 24 is Hyprland's own default.

local THEME = "Kurenai"

local function size()
  local base = os.getenv("XDG_DATA_HOME")
  if not base or base == "" then base = (os.getenv("HOME") or "") .. "/.local/share" end
  local f = io.open(base .. "/kurenai/cursor.size", "r")
  local n = 24
  if f then
    n = tonumber((f:read("*l") or ""):match("^%s*(%d+)%s*$")) or 24
    f:close()
  end
  if n < 8 or n > 128 then n = 24 end
  return n
end

local S = size()

hl.env("XCURSOR_THEME", THEME)
hl.env("XCURSOR_SIZE", tostring(S))
hl.env("HYPRCURSOR_THEME", THEME)
hl.env("HYPRCURSOR_SIZE", tostring(S))

-- the compositor's own cursor: fires once per session, when Hyprland is ready
hl.on("hyprland.start", function()
  hl.exec_cmd("hyprctl setcursor " .. THEME .. " " .. tostring(S))
end)
