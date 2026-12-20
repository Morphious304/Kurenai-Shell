#!/usr/bin/env bash
# KURENAI installer: what can be installed and switched on (sourced by install.sh; not run alone).
#
# The package names are the ones the README lists. Nothing here claims where a package lives: whether a name is in your enabled
# repositories, already installed, or probably in the AUR is looked up on YOUR machine each time (`pacman -Q` / `pacman -Si`).
#
# PKGS row:  id | pacman name | tier | group | minimal | full | hardware | needs-feature | label | why
#   tier       R required, F recommended, O optional
#   minimal/full   1 = part of that profile
#   hardware   -, nvidia, fprint   (Full only includes it when this machine looks like it has it)
#   needs-feature  - or a FEATS id: the package is only wanted while that feature is on
PKGS='
hyprland|hyprland|R|Core|1|1|-|-|Hyprland|The compositor. 0.55 or newer (Lua config).
quickshell|quickshell|R|Core|1|1|-|-|Quickshell|Runs the shell itself.
font-ui|adwaita-fonts|F|Fonts|1|1|-|-|Adwaita fonts|The shell UI font. Without it text falls back to a default.
font-mono|ttf-jetbrains-mono-nerd|F|Fonts|1|1|-|-|JetBrains Mono Nerd|Icons and monospaced text. Without it icons show as empty boxes.
font-cjk|noto-fonts-cjk|F|Fonts|1|1|-|-|Noto CJK|Japanese characters in the bar, lock screen and Settings.
pipewire|pipewire|F|Services|1|1|-|-|PipeWire|Audio. Most desktops already run it.
wireplumber|wireplumber|F|Services|1|1|-|-|WirePlumber|Audio session manager for PipeWire.
networkmanager|networkmanager|F|Services|1|1|-|-|NetworkManager|Wi-Fi in quick settings.
upower|upower|F|Services|1|1|-|-|UPower|Battery level.
bluez|bluez|F|Services|0|1|-|-|BlueZ|Bluetooth in quick settings.
rofi|rofi|O|Launchers|1|1|-|-|Rofi|The fallback launcher. Keep this: it works when the shell is not running.
awww|awww|O|Wallpapers|0|1|-|-|awww|Sets the wallpaper and powers the Walls tab.
matugen|matugen|O|Wallpapers|0|1|-|wallcolors|matugen|Wallpaper colours: recolours the shell from your wallpaper.
brightnessctl|brightnessctl|O|Hardware|1|1|-|-|brightnessctl|Brightness slider and keys.
ppd|power-profiles-daemon|O|Hardware|0|1|-|-|power-profiles-daemon|Power profile tile (Saver / Balanced / Performance).
hyprsunset|hyprsunset|O|Hardware|0|1|-|-|hyprsunset|Night light.
nvidia-prime|nvidia-prime|O|Hardware|0|1|nvidia|-|nvidia-prime|The Prime tab in the launcher (prime-run), for hybrid NVIDIA laptops.
cliphist|cliphist|O|Clipboard|1|1|-|-|cliphist|Clipboard history.
wl-clipboard|wl-clipboard|O|Clipboard|1|1|-|-|wl-clipboard|Copy and paste from the shell and from scripts.
xdg-utils|xdg-utils|O|Clipboard|1|1|-|-|xdg-utils|Opening files and links.
hypridle|hypridle|O|Lock and idle|0|1|-|-|hypridle|Lock on idle and before sleep (set up later, see the lock screen steps).
fprintd|fprintd|O|Lock and idle|0|1|fprint|-|fprintd|Fingerprint unlock, only useful if the machine has a reader.
playerctl|playerctl|O|Media|1|1|-|-|playerctl|Media keys.
libnotify|libnotify|O|Media|1|1|-|-|libnotify|notify-send, for test notifications.
nm-editor|nm-connection-editor|O|Quick settings shortcuts|0|1|-|-|nm-connection-editor|Network settings button.
pwvucontrol|pwvucontrol|O|Quick settings shortcuts|0|1|-|-|pwvucontrol|Audio settings button (pavucontrol also works).
blueman|blueman|O|Quick settings shortcuts|0|1|-|-|blueman|Bluetooth settings button (overskride also works).
hyprshutdown|hyprshutdown|O|Power|0|1|-|-|hyprshutdown|The fallback exit screen, used when the KURENAI exit screen is not available.
kitty|kitty|O|Terminal|0|0|-|-|kitty|A terminal for the launcher Run tab. Added by default only when no terminal is found.
librsvg|librsvg|O|Cursor|0|1|-|cursor|librsvg|rsvg-convert, to recolour the Sumi cursor (Xcursor).
xcursorgen|xorg-xcursorgen|O|Cursor|0|1|-|cursor|xorg-xcursorgen|xcursorgen, to recolour the Sumi cursor (Xcursor).
hyprcursor|hyprcursor|O|Cursor|0|1|-|cursor|hyprcursor|hyprcursor-util, to recolour the Sumi cursor (hyprcursor).
fastfetch-pkg|fastfetch|O|Fastfetch|0|0|-|fastfetch|fastfetch|The system summary that the fastfetch look themes.
cam-qt|qt6-multimedia|O|Camera (optional app)|0|0|-|-|qt6-multimedia|Picture and recording for the camera app.
cam-qt-ffmpeg|qt6-multimedia-ffmpeg|O|Camera (optional app)|0|0|-|-|qt6-multimedia-ffmpeg|The ffmpeg backend of qt6-multimedia that the camera app uses.
cam-v4l|v4l-utils|O|Camera (optional app)|0|0|-|-|v4l-utils|v4l2-ctl, for the camera Pro mode (exposure, white balance, colour sliders).
cam-ffmpeg|ffmpeg|O|Camera (optional app)|0|0|-|-|ffmpeg|Finishes recorded videos.
cam-jpeg|libjpeg-turbo|O|Camera (optional app)|0|0|-|-|libjpeg-turbo|jpegtran: mirrors photos without re-compressing them.
glass-git|git|O|Glass build tools|0|1|-|glass|git|hyprpm fetches the glass plugin with git.
glass-cmake|cmake|O|Glass build tools|0|1|-|glass|cmake|hyprpm builds the glass plugin from source.
glass-meson|meson|O|Glass build tools|0|1|-|glass|meson|hyprpm builds with meson.
glass-cpio|cpio|O|Glass build tools|0|1|-|glass|cpio|hyprpm needs it.
glass-pkgconf|pkgconf|O|Glass build tools|0|1|-|glass|pkgconf|hyprpm needs it.
glass-gcc|gcc|O|Glass build tools|0|1|-|glass|gcc|hyprpm needs a C++ compiler.
adw-gtk3|adw-gtk-theme|O|Apps to colour (only if you use them)|0|1|-|-|adw-gtk-theme|GTK apps can follow the shell colours.
qt6ct|qt6ct|O|Apps to colour (only if you use them)|0|1|-|-|qt6ct|Qt apps can follow the shell colours.
qt5ct|qt5ct|O|Apps to colour (only if you use them)|0|0|-|-|qt5ct|Older Qt apps.
btop|btop|O|Apps to colour (only if you use them)|0|0|-|-|btop|Terminal system monitor.
yazi|yazi|O|Apps to colour (only if you use them)|0|0|-|-|yazi|Terminal file manager.
zathura|zathura|O|Apps to colour (only if you use them)|0|0|-|-|zathura|PDF viewer.
neovim|neovim|O|Apps to colour (only if you use them)|0|0|-|-|neovim|Editor.
spicetify|spicetify-cli|O|Apps to colour (only if you use them)|0|0|-|-|spicetify|Spotify theming (needs Spotify).
pacsea|pacsea|O|Apps to colour (only if you use them)|0|0|-|-|pacsea|Package browser.
lazygit|lazygit|O|Apps to colour (only if you use them)|0|0|-|-|lazygit|Git interface.
firefox|firefox|O|Apps to colour (only if you use them)|0|0|-|-|firefox|Browser (its theme is opt-in).
'

# FEATS row:  id | group | minimal | full | label | what it does (and how to undo it)
FEATS='
hook_theme|Switch on|1|1|Appearance module|Adds ONE marked line to hyprland.lua (borders, gaps, motion; backup first). Undo: kurenai-ctl disable
hook_binds|Switch on|1|1|Keybinds|Adds ONE marked line for the KURENAI keybinds (SUPER+SPACE launcher, SUPER+A quick settings, SUPER+O overview ...). A clash check runs first. Undo: kurenai-ctl disable-binds
notif|Switch on|1|1|Notifications|Makes KURENAI the notification daemon. mako, dunst or swaync, if running, are stopped and remembered. Undo: kurenai-ctl notif-restore
autostart|Switch on|1|1|Start with the session|Adds ONE marked line so the shell starts when Hyprland does. Undo: kurenai-ctl disable-autostart
start|Switch on|1|1|Start the shell now|Starts the shell detached (it only works inside a running Hyprland session).
wallcolors|Look|0|1|Wallpaper colours|The shell, lock screen, Rofi and window borders follow your wallpaper (needs matugen). Undo: kurenai-ctl theme off
fastfetch|Look|0|0|fastfetch look|Your terminal system summary in the KURENAI style (text-art logo). Your current ~/.config/fastfetch/config.jsonc is saved first. Undo: kurenai-fastfetch uninstall
cursor|Look|0|1|Sumi cursor|The ink-brush cursor in Xcursor and hyprcursor, following the shell colours. One marked line. Undo: kurenai-ctl disable-cursor
glass|Look|0|1|Glass (experimental)|Blur and edge light behind translucent panels, through the hyprglass plugin built with hyprpm. It once froze the author machine, so it has its own extra question at the end. Undo: kurenai-ctl disable-glass
reduce|Performance|1|0|Reduce motion|No fades or slides in the shell, and Hyprland animations off. Lighter and calmer. Undo: kurenai-conf set reduceMotion false
live|Performance|0|1|Live window pictures|The workspace overview and hover preview show live video of the windows on screen. Off: still pictures. Undo: Settings > Workspaces
'

# app colours the installer can attach (kurenai-ctl theme extra NAME on). The id is the name that command takes.
EXTRAS='
kitty|kitty|kitty.conf gets one include line
gtk|adw-gtk-theme|GTK 3/4 colour files
qt|qt6ct|qt6ct colour scheme
btop|btop|btop theme
yazi|yazi|yazi theme
zathura|zathura|zathura colours
hyprtoolkit|hyprshutdown|fallback exit screen colours (hyprshutdown)
nvim|neovim|a Neovim colour scheme file
spicetify|spicetify-cli|spicetify colours
pacsea|pacsea|pacsea theme.conf
lazygit|lazygit|lazygit theme
'
# NOTE: the `theme extra` names above are the ones `kurenai-ctl theme extras` lists on a real install; flow.sh asks that command
# for its own list at run time and only offers the intersection, so a name that does not exist is never run.

# ---- machine checks (all read-only) -------------------------------------------------------------------------------------
have() { command -v "$1" >/dev/null 2>&1; }

is_arch() {
  have pacman || return 1
  local f="${KURENAI_OS_RELEASE:-/etc/os-release}"
  [ -r "$f" ] || return 0
  grep -qiE '^(ID|ID_LIKE)=.*arch' "$f"
}

HW_NVIDIA=0; HW_FPRINT=0; HAS_TERMINAL=0
detect_hardware() {
  if [ -d /proc/driver/nvidia ] || { have lspci && lspci 2>/dev/null | grep -qiE 'nvidia'; }; then HW_NVIDIA=1; fi
  if have lsusb && lsusb 2>/dev/null | grep -qiE 'fingerprint|goodix|validity|synaptics.*(fp|biometric)|elan.*fingerprint'; then HW_FPRINT=1; fi
  local t
  for t in kitty alacritty foot wezterm ghostty konsole gnome-terminal xterm st urxvt; do have "$t" && { HAS_TERMINAL=1; break; }; done
  return 0
}

# status of one package name: installed | repo | other (not installed, not in the enabled repositories: AUR or a typo) | unknown
pkg_status() {
  local p="$1"
  have pacman || { echo unknown; return; }
  if pacman -Qq "$p" >/dev/null 2>&1; then echo installed
  elif pacman -Si "$p" >/dev/null 2>&1; then echo repo
  elif pacman -Qqe 2>/dev/null | grep -qx "$p" ; then echo installed
  else echo other; fi
}

# a package that is "provided" by an installed one (pacman -Qq on a virtual name fails): -T prints what is missing
pkg_provided() { pacman -T "$1" >/dev/null 2>&1; }

aur_helper() { local h; for h in paru yay; do have "$h" && { echo "$h"; return; }; done; echo ""; }

# valid pacman package names: lowercase letters, digits and @ . _ + - , not starting with - or .
valid_pkg_name() { [[ "$1" =~ ^[a-z0-9@_+][a-z0-9@._+-]*$ ]] && [ "${#1}" -le 100 ]; }

# the pieces of a table, one row per call:  rows "$PKGS"  then  IFS='|' read -r ...
rows() { printf '%s\n' "$1" | sed '/^[[:space:]]*$/d'; }
