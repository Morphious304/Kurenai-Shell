#!/usr/bin/env bash
# KURENAI file deployer: copies the shell into place after a backup. It does NOT edit hyprland.lua, does NOT install packages and
# does NOT start anything. It is what `bash install.sh` runs for the file part (install and upgrade alike); it can also be run alone.
# Every file you may have edited is kept or moved aside, never deleted (see docs/MANUAL.md, "Updating").
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN="$HOME/.local/bin"
STATE="${XDG_DATA_HOME:-$HOME/.local/share}/kurenai"

# A brand-new user may have no Hyprland config folder yet (Hyprland not started once): make it; the hooks that edit hyprland.lua
# are a separate step and are skipped while there is no hyprland.lua.
mkdir -p "$CFG/hypr"

# Never replace the lock screen's files while the screen is locked.
if [ "${KURENAI_FORCE:-0}" != "1" ] && command -v qs >/dev/null 2>&1 && [ "$(qs -c kurenai-lock ipc call lock status 2>/dev/null || true)" = "locked" ]; then
  echo "The locker says the screen is locked, so I refuse to change the lock screen's files." >&2
  echo "If you are reading this in your normal desktop, that state is stale (an older bug). Then either run" >&2
  echo "   kurenai-ctl lock-reset      and re-run this installer, or just" >&2
  echo "   KURENAI_FORCE=1 bash install.sh" >&2
  exit 1
fi

mkdir -p "$BIN" "$CFG/quickshell" "$STATE"

echo "1/6 Backing up current config..."
bash "$SRC/bin/kurenai-ctl" backup

TS="$(date +%Y%m%d-%H%M%S)"
REPLACED="$STATE/replaced-$TS"

echo "2/6 Installing Hyprland modules (theme, binds, autostart, lock, glass, cursor)..."
# kurenai.lua is KURENAI's own; binds/autostart may have been edited by you, so those are
# only created if missing. If yours differs, the new version is saved as <file>.new to merge by hand.
if [ -e "$CFG/hypr/kurenai.lua" ]; then mkdir -p "$REPLACED"; mv "$CFG/hypr/kurenai.lua" "$REPLACED/"; fi
cp "$SRC/hypr/kurenai.lua" "$CFG/hypr/kurenai.lua"
# sha256 of the kurenai-binds.lua the PREVIOUS release shipped. If yours is byte-for-byte that file you never
# edited it, so the new one can replace it (the backup above has your copy). Anything else is kept.
PREV_BINDS_SHA="5340e92579ad81d698ac025ea3f78592d7176cbdf77cbf676dc82856490e7884 a6498c7f57a3c3ceab2e83b8c4a3f37caf4dec01a7f7c9c51fe578048ffdbdd8 2f8b289bf2889d9fc8cffddc7fdaf40e6f3bab6fe4fa311e2e408c1fc87783f1"   # the three earlier releases (the last one has SUPER + SHIFT + SPACE for Rofi)
for f in kurenai-binds.lua kurenai-autostart.lua kurenai-lock.lua kurenai-glass.lua kurenai-glass-designs.lua kurenai-cursor.lua; do
  if [ ! -e "$CFG/hypr/$f" ]; then
    cp "$SRC/hypr/$f" "$CFG/hypr/$f"
  elif ! cmp -s "$SRC/hypr/$f" "$CFG/hypr/$f"; then
    if [ "$f" = "kurenai-glass.lua" ] && ! grep -q '^local LOADER' "$CFG/hypr/$f"; then
      # the first release of this module loaded the plugin WHILE the config was read, which can stop Hyprland from finishing its
      # start (it froze a real machine). It is replaced on purpose, never kept; your copy goes to the backup folder.
      mkdir -p "$REPLACED"; cp "$CFG/hypr/$f" "$REPLACED/kurenai-glass.lua.v1"
      lite="$(sed -nE 's/^local PROFILE[[:space:]]*=[[:space:]]*"(lite)".*/\1/p' "$CFG/hypr/$f" | head -1)"
      cp "$SRC/hypr/$f" "$CFG/hypr/$f"
      [ "$lite" = "lite" ] && sed -i 's/^local PROFILE = "full"/local PROFILE = "lite"/' "$CFG/hypr/$f"
      rm -f "$CFG/hypr/$f.new"
      echo "     $f: replaced the first version (it loaded the plugin too early and could freeze the start). Your old copy: $REPLACED/kurenai-glass.lua.v1"
    elif [ "$f" = "kurenai-binds.lua" ] && case " $PREV_BINDS_SHA " in *" $(sha256sum "$CFG/hypr/$f" | cut -d' ' -f1) "*) true ;; *) false ;; esac; then
      cp "$SRC/hypr/$f" "$CFG/hypr/$f"
      echo "     $f was an unmodified earlier version: updated (now reads your remaps from the Settings window; your old copy is in the backup)"
    else
      cp "$SRC/hypr/$f" "$CFG/hypr/$f.new"
      echo "     kept your existing $f; new version saved as $f.new (diff $CFG/hypr/$f $CFG/hypr/$f.new)"
    fi
  fi
done
# kurenai-hypr.lua is GENERATED later by `kurenai-hypr apply`. Only a harmless placeholder is put here so the hook can be
# enabled first; an existing (generated) file is never touched.
[ -e "$CFG/hypr/kurenai-hypr.lua" ] || cp "$SRC/hypr/kurenai-hypr.lua" "$CFG/hypr/kurenai-hypr.lua"

echo "3/6 Installing Quickshell configs (qs -c kurenai, qs -c kurenai-lock, qs -c kurenai-settings)..."
if [ -d "$CFG/quickshell/kurenai" ]; then
  mkdir -p "$REPLACED"; mv "$CFG/quickshell/kurenai" "$REPLACED/quickshell-kurenai"
fi
cp -r "$SRC/quickshell/kurenai" "$CFG/quickshell/kurenai"

# the lock screen is its own config, so a mistake in one can never break the other
if [ -d "$CFG/quickshell/kurenai-lock" ]; then
  mkdir -p "$REPLACED"; mv "$CFG/quickshell/kurenai-lock" "$REPLACED/quickshell-kurenai-lock"
fi
cp -r "$SRC/quickshell/kurenai-lock" "$CFG/quickshell/kurenai-lock"
# (self-contained on purpose: a copy of the theme, not a link that could break)
cp "$CFG/quickshell/kurenai/Theme.qml" "$CFG/quickshell/kurenai-lock/Theme.qml"
# if you had customised Config.qml of the lock before, it is in $REPLACED: re-apply your edits there

# the Settings window: also its own config, with its own copy of the theme (so it opens even when the shell is broken or stopped)
if [ -d "$CFG/quickshell/kurenai-settings" ]; then
  mkdir -p "$REPLACED"; mv "$CFG/quickshell/kurenai-settings" "$REPLACED/quickshell-kurenai-settings"
fi
cp -r "$SRC/quickshell/kurenai-settings" "$CFG/quickshell/kurenai-settings"
cp "$CFG/quickshell/kurenai/Theme.qml" "$CFG/quickshell/kurenai-settings/Theme.qml"

echo "4/6 Installing kurenai-ctl, kurenai-conf, kurenai-hypr, kurenai-settings and helpers to $BIN..."
install -m 0755 "$SRC/bin/kurenai-ctl" "$BIN/kurenai-ctl"
install -m 0755 "$SRC/bin/kurenai-conf" "$BIN/kurenai-conf"          # settings store, favourites, bind remaps
install -m 0755 "$SRC/bin/kurenai-hypr" "$BIN/kurenai-hypr"          # monitors and input, with a revert timer
install -m 0755 "$SRC/bin/kurenai-settings" "$BIN/kurenai-settings"  # opens the Settings window
# a normal application entry, so Rofi (drun) and the launcher list "KURENAI Settings". Its Exec= is the ABSOLUTE path of the
# program: Rofi starts entries without ~/.local/bin on PATH, so a bare "kurenai-settings" fails there.
"$BIN/kurenai-ctl" desktop-entry install || echo "   (could not write the application entry; run later: kurenai-ctl desktop-entry install)"
install -m 0755 "$SRC/bin/kurenai-lock-supervisor" "$BIN/kurenai-lock-supervisor"
install -m 0755 "$SRC/bin/kurenai-glass-start" "$BIN/kurenai-glass-start"
install -m 0755 "$SRC/bin/kurenai-clip" "$BIN/kurenai-clip"          # clipboard-history engine
install -m 0755 "$SRC/bin/kurenai-session" "$BIN/kurenai-session"      # log out / restart / shut down, closing apps first (the KURENAI exit screen, or hyprshutdown)
install -m 0755 "$SRC/bin/kurenai-exit" "$BIN/kurenai-exit"            # the engine behind the KURENAI exit screen (asks windows to close, waits, then leaves)
install -m 0755 "$SRC/bin/kurenai-sysmon" "$BIN/kurenai-sysmon"      # read-only snapshot for the system monitor
install -m 0755 "$SRC/fastfetch/kurenai-fastfetch" "$BIN/kurenai-fastfetch"   # installs the fastfetch look (only when you ask: kurenai-fastfetch install)
rm -rf "$STATE/fastfetch"; mkdir -p "$STATE/fastfetch"; cp "$SRC/fastfetch/config.jsonc" "$SRC/fastfetch/kurenai-logo.txt" "$STATE/fastfetch/"   # its files; ~/.config/fastfetch is not touched here
install -m 0755 "$SRC/bin/kurenai-icons" "$BIN/kurenai-icons"          # finds icon files in every installed theme (launcher icons Qt cannot find)
install -m 0755 "$SRC/bin/kurenai-cursor-build" "$BIN/kurenai-cursor-build"   # builds the cursor theme (Xcursor + hyprcursor) from SVGs
# the finished Sumi cursor theme, default colours, both formats. It is only COPIED to ~/.local/share/icons/Kurenai when you run
# `kurenai-ctl cursor-install` or `enable-cursor`; nothing outside the KURENAI folder changes here.
rm -rf "$STATE/cursor/Kurenai"; mkdir -p "$STATE/cursor"; cp -a "$SRC/cursor/dist/Kurenai" "$STATE/cursor/Kurenai"
# the camera is optional and is only installed when you ask: bash bin/kurenai-camera install (docs/CAMERA.md). If it is ALREADY installed,
# refresh it with this release (the old copy is moved aside, never deleted; your photos, videos and camera settings are not touched).
if [ -f "$CFG/quickshell/kurenai-camera/shell.qml" ]; then
  if bash "$SRC/bin/kurenai-camera" install >/dev/null 2>&1; then echo "     camera refreshed (kurenai-camera status)"
  else echo "     (could not refresh the camera: run  bash $SRC/bin/kurenai-camera install  to see why)"; fi
fi
mkdir -p "$STATE/clipboard/pins" && chmod 700 "$STATE/clipboard" "$STATE/clipboard/pins"   # pins/history metadata: private
cp "$SRC/hypr/hypridle.kurenai.conf" "$CFG/hypr/hypridle.kurenai.conf"      # a sample only; see: kurenai-ctl lock-hypridle

echo "5/6 Preparing launcher storage and the Rofi theme..."
if [ ! -f "$STATE/launcher.json" ]; then
  printf '{\n  "favorites": [],\n  "recent": [],\n  "primeFavorites": [],\n  "primeRecent": []\n}\n' > "$STATE/launcher.json"
fi
# the Run tab's command history can contain secrets typed into commands: private to you from the start
if [ ! -f "$STATE/runhistory.json" ]; then
  ( umask 077; printf '{\n  "commands": []\n}\n' > "$STATE/runhistory.json" )
fi
chmod 600 "$STATE/runhistory.json" 2>/dev/null || true
# Rofi theme: a file of its own in ~/.config/rofi/themes. Your config.rasi is never touched.
mkdir -p "$CFG/rofi/themes"
if [ -e "$CFG/rofi/themes/kurenai.rasi" ] && ! cmp -s "$SRC/rofi/kurenai.rasi" "$CFG/rofi/themes/kurenai.rasi"; then
  # a file made by `kurenai-ctl theme` (wallpaper colours) is generated, not yours: no backup needed
  if ! grep -q 'WALLPAPER VERSION' "$CFG/rofi/themes/kurenai.rasi"; then
    mkdir -p "$REPLACED"; mv "$CFG/rofi/themes/kurenai.rasi" "$REPLACED/rofi-kurenai.rasi"
  fi
fi
cp "$SRC/rofi/kurenai.rasi" "$CFG/rofi/themes/kurenai.rasi"

echo "6/6 Preparing wallpaper colours (matugen templates; off until you switch it on)..."
# templates: ours, replaced on every install. The palette file always exists (an empty one = built-in colours),
# so the shell and the lock screen have something to watch from the first start.
if [ -d "$STATE/matugen" ]; then mkdir -p "$REPLACED"; mv "$STATE/matugen" "$REPLACED/matugen-templates"; fi
cp -r "$SRC/matugen" "$STATE/matugen"
cp "$SRC/rofi/kurenai.rasi" "$STATE/matugen/kurenai.default.rasi"
[ -f "$STATE/palette.json" ] || printf '{\n  "enabled": false\n}\n' > "$STATE/palette.json"
[ -f "$CFG/hypr/kurenai-colors.lua" ] || cp "$SRC/hypr/kurenai-colors.lua" "$CFG/hypr/kurenai-colors.lua"
# app colours (kitty, gtk, qt, btop, yazi, zathura, nvim, spicetify, pacsea, lazygit, firefox, cursor, hyprtoolkit): our templates; your attach state and saved settings stay
mkdir -p "$STATE/extras"
for d in "$SRC"/extras/*/; do n="$(basename "$d")"; rm -rf "$STATE/extras/$n"; cp -r "$d" "$STATE/extras/$n"; done
cp "$SRC"/extras/*.awk "$STATE/extras/"
THEME_ON=0; grep -qx 'enabled=1' "$STATE/theme.conf" 2>/dev/null && THEME_ON=1
if [ "$THEME_ON" = 0 ] && grep -q '^extras=.' "$STATE/theme.conf" 2>/dev/null; then
  "$BIN/kurenai-ctl" theme extras apply 2>/dev/null || true
fi
if [ "$THEME_ON" = 1 ]; then
  # the files above were just reset to the defaults; recolour from the current wallpaper again
  # (if this fails the built-in colours stay, nothing breaks)
  { [ -s "$STATE/theme.source" ] && [ -r "$(cat "$STATE/theme.source")" ] && "$BIN/kurenai-ctl" theme-apply --auto "$(cat "$STATE/theme.source")"; } 2>/dev/null \
    || "$BIN/kurenai-ctl" theme-sync --force --auto 2>/dev/null || echo "     (wallpaper colours are on but could not be re-applied now: kurenai-ctl theme sync)"
fi

echo
echo "Files installed. Nothing has been activated or started by this step."
[ -n "${REPLACED:-}" ] && [ -d "$REPLACED" ] && echo "Replaced files were moved to: $REPLACED"
exit 0
