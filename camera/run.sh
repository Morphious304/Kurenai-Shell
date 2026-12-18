#!/usr/bin/env bash
# Kurenai Camera, stage 2 (Minimal photo and review). Run from this folder; installs nothing.
cd "$(dirname "$(readlink -f "$0")")" || exit 1
command -v qs >/dev/null || { echo "Quickshell (qs) is not installed"; exit 1; }
export KCAM_DEV="${KCAM_DEV:-/dev/video0}"
export KCAM_PHOTOS="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Kurenai Camera"
export KCAM_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/kurenai-camera"
mkdir -p "$KCAM_PHOTOS" "$KCAM_CONFIG"
export KCAM_DIR="$PWD"
export KCAM_STAGE="${XDG_RUNTIME_DIR:-/tmp}/kurenai-camera"   # photos land here before being filed
mkdir -p "$KCAM_STAGE"
command -v wl-copy >/dev/null && export KCAM_COPY=1
command -v jpegtran >/dev/null || echo "jpegtran (libjpeg-turbo) is missing: photos cannot be mirrored"

# remember the one camera setting the app changes, and put it back on exit
state="${XDG_RUNTIME_DIR:-/tmp}/kurenai-camera.saved"
ctl=exposure_dynamic_framerate
[ -s "$state" ] || v4l2-ctl -d "$KCAM_DEV" --get-ctrl=$ctl 2>/dev/null | awk '{print $2}' > "$state"
restore() { [ -s "$state" ] && v4l2-ctl -d "$KCAM_DEV" --set-ctrl=$ctl="$(cat "$state")" && rm -f "$state"; }
trap restore EXIT

qs -p "$PWD"
