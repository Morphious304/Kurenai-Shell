#!/usr/bin/env bash
# kurenai-camera: the KURENAI camera (its own Quickshell config, "kurenai-camera"; it opens with the shell stopped).
#   kurenai-camera                      open it (a second start just focuses the first)
#   kurenai-camera --debug              open it in this terminal with the live log
#   kurenai-camera status               what is installed, and what it needs
#   kurenai-camera install              copy the app, this launcher and the Rofi entry into place (run from the KURENAI folder)
#   kurenai-camera uninstall            move the app aside and remove the entry (photos, videos and your camera settings stay)
#   kurenai-camera desktop-entry [install|remove]
# Run from inside the app folder (as run.sh) it starts that folder directly, for trying a build before installing it.
set -u
SELF="$(readlink -f "$0" 2>/dev/null || echo "$0")"; HERE="$(dirname "$SELF")"
QS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell"; APP="$QS_DIR/kurenai-camera"
BIN="$HOME/.local/bin"; STATE="${XDG_DATA_HOME:-$HOME/.local/share}/kurenai"
DESK_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"; DESK="$DESK_DIR/kurenai-camera.desktop"
msg() { printf 'kurenai-camera: %s\n' "$*" >&2; command -v notify-send >/dev/null 2>&1 && notify-send -a "KURENAI Camera" "KURENAI Camera" "$*" 2>/dev/null; return 0; }
die() { msg "$*"; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
stamp() { date +%Y%m%d-%H%M%S; }

desktop_entry() {
  case "${1:-install}" in
    install) [ -x "$BIN/kurenai-camera" ] || die "not installed at $BIN/kurenai-camera: run kurenai-camera install"
             mkdir -p "$DESK_DIR"
             printf '%s\n' '[Desktop Entry]' 'Type=Application' 'Version=1.0' 'Name=KURENAI Camera' 'GenericName=Camera' \
               'Comment=Photos and video from the built-in camera, with a Minimal and a Pro mode' "Exec=$BIN/kurenai-camera" \
               'Icon=camera-photo' 'Terminal=false' 'Categories=AudioVideo;Video;Graphics;Photography;' \
               'Keywords=kurenai;camera;webcam;photo;video;' 'StartupNotify=false' > "$DESK.tmp" && mv -f "$DESK.tmp" "$DESK" || die "cannot write $DESK"
             have update-desktop-database && update-desktop-database "$DESK_DIR" >/dev/null 2>&1
             echo "application entry written: $DESK  (Exec=$BIN/kurenai-camera, an absolute path, so Rofi can start it)" ;;
    remove)  if [ -f "$DESK" ]; then rm -f "$DESK"; have update-desktop-database && update-desktop-database "$DESK_DIR" >/dev/null 2>&1; echo "removed $DESK"; else echo "no application entry."; fi ;;
    *) die "usage: kurenai-camera desktop-entry [install|remove]" ;;
  esac
}

install_app() {
  local src="$HERE/../quickshell/kurenai-camera"
  [ -f "$src/shell.qml" ] || die "run this from the KURENAI folder: $src/shell.qml not found"
  if [ -d "$APP" ]; then mkdir -p "$STATE/replaced-$(stamp)" && mv "$APP" "$STATE/replaced-$(stamp)/quickshell-kurenai-camera"; fi
  mkdir -p "$QS_DIR" "$BIN" && cp -r "$src" "$APP" || die "could not copy the app to $APP"
  [ -f "$QS_DIR/kurenai/Theme.qml" ] && cp "$QS_DIR/kurenai/Theme.qml" "$APP/Theme.qml"   # same look as the shell
  [ "$SELF" = "$BIN/kurenai-camera" ] || install -m 0755 "$SELF" "$BIN/kurenai-camera"
  echo "installed: $APP and $BIN/kurenai-camera"
  desktop_entry install
}

uninstall_app() {
  [ -d "$APP" ] && { mkdir -p "$STATE/removed-$(stamp)" && mv "$APP" "$STATE/removed-$(stamp)/quickshell-kurenai-camera" && echo "app moved to $STATE/removed-*/ (nothing deleted)"; }
  desktop_entry remove
  rm -f "$BIN/kurenai-camera" && echo "removed $BIN/kurenai-camera"
  echo "Your photos, videos and ~/.config/kurenai-camera are untouched."
}

status() {
  [ -f "$APP/shell.qml" ] && echo "app:      installed ($APP)" || echo "app:      NOT installed (run: kurenai-camera install, from the KURENAI folder)"
  [ -x "$BIN/kurenai-camera" ] && echo "launcher: $BIN/kurenai-camera" || echo "launcher: not in $BIN"
  [ -f "$DESK" ] && echo "entry:    $DESK" || echo "entry:    none (kurenai-camera desktop-entry install)"
  if [ -f "$APP/Theme.qml" ] && [ -f "$QS_DIR/kurenai/Theme.qml" ]; then
    cmp -s "$APP/Theme.qml" "$QS_DIR/kurenai/Theme.qml" && echo "theme:    matches the shell" || echo "theme:    differs from the shell (kurenai-ctl lock-sync-theme, or install again)"; fi
  local c
  for c in qs v4l2-ctl ffmpeg jpegtran wl-copy; do have "$c" && echo "  ok      $c" || echo "  MISSING $c"; done
  echo "(needed: quickshell, qt6-multimedia + qt6-multimedia-ffmpeg, v4l-utils; ffmpeg for video, libjpeg-turbo for Mirror, wl-clipboard for Copy)"
}

case "${1:-}" in
  install) install_app; exit 0 ;;
  uninstall) uninstall_app; exit 0 ;;
  status) status; exit 0 ;;
  desktop-entry) desktop_entry "${2:-install}"; exit 0 ;;
esac

# ---- open it ----
if [ -f "$HERE/shell.qml" ]; then DIR="$HERE"; RUN=(qs -p "$HERE"); else DIR="$APP"; RUN=(qs -c kurenai-camera); fi
have qs || die "Quickshell (qs) is not installed or not on PATH. Install it first: sudo pacman -S quickshell"
[ -f "$DIR/shell.qml" ] || die "the camera is not installed ($DIR/shell.qml is missing): run kurenai-camera install"

RT="${XDG_RUNTIME_DIR:-/tmp}"
if have flock; then   # one camera window at a time
  exec 9>"$RT/kurenai-camera.lock"
  flock -n 9 || { have hyprctl && hyprctl dispatch focuswindow "title:^Kurenai Camera$" >/dev/null 2>&1; exit 0; }
fi
export KCAM_DIR="$DIR" KCAM_DEV="${KCAM_DEV:-/dev/video0}" KCAM_STATE="$RT/kurenai-camera.controls"
export KCAM_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/kurenai-camera" KCAM_STAGE="$RT/kurenai-camera"
export KCAM_PHOTOS="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Kurenai Camera"
export KCAM_VIDEOS="$(xdg-user-dir VIDEOS 2>/dev/null || echo "$HOME/Videos")/Kurenai Camera"
mkdir -p "$KCAM_PHOTOS" "$KCAM_VIDEOS" "$KCAM_CONFIG" "$KCAM_STAGE"
have wl-copy && export KCAM_COPY=1
have jpegtran || msg "jpegtran (libjpeg-turbo) is missing: photos cannot be mirrored"
have ffmpeg || msg "ffmpeg is missing: videos cannot be finished"
# Qt would pick the NVIDIA hardware encoder, which rejects this camera's frames; an empty list means software encoding
export QT_FFMPEG_ENCODING_HW_DEVICE_TYPES=
export KCAM_LASTVIDEO="$(ls -t "$KCAM_VIDEOS"/*.mp4 2>/dev/null | head -n1)"

# every camera setting is saved first and put back on exit, even after a crash or Ctrl+C
if have v4l2-ctl; then
  bash "$DIR/kcam-ctl.sh" save "$KCAM_DEV"
  trap 'bash "$DIR/kcam-ctl.sh" restore "$KCAM_DEV"' EXIT
fi
if [ "${1:-}" = "--debug" ] || [ -t 1 ]; then "${RUN[@]}"; else "${RUN[@]}" >/dev/null 2>&1; fi
