#!/usr/bin/env bash
# Kurenai Camera, stage 4 (photo, video, Pro and review). Run from this folder; installs nothing.
cd "$(dirname "$(readlink -f "$0")")" || exit 1
command -v qs >/dev/null || { echo "Quickshell (qs) is not installed"; exit 1; }
export KCAM_DEV="${KCAM_DEV:-/dev/video0}"
export KCAM_PHOTOS="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Kurenai Camera"
export KCAM_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/kurenai-camera"
mkdir -p "$KCAM_PHOTOS" "$KCAM_CONFIG"
export KCAM_VIDEOS="$(xdg-user-dir VIDEOS 2>/dev/null || echo "$HOME/Videos")/Kurenai Camera"
mkdir -p "$KCAM_VIDEOS"
export KCAM_LASTVIDEO="$(ls -t "$KCAM_VIDEOS"/*.mp4 2>/dev/null | head -n1)"
command -v ffmpeg >/dev/null || echo "ffmpeg is missing: videos cannot be mirrored"
export KCAM_DIR="$PWD"
export KCAM_STAGE="${XDG_RUNTIME_DIR:-/tmp}/kurenai-camera"   # photos land here before being filed
mkdir -p "$KCAM_STAGE"
command -v wl-copy >/dev/null && export KCAM_COPY=1
command -v jpegtran >/dev/null || echo "jpegtran (libjpeg-turbo) is missing: photos cannot be mirrored"

# remember every camera setting, and put them all back on exit
export KCAM_STATE="${XDG_RUNTIME_DIR:-/tmp}/kurenai-camera.controls"
bash ./kcam-ctl.sh save "$KCAM_DEV"
trap 'bash ./kcam-ctl.sh restore "$KCAM_DEV"' EXIT

# Qt picks the NVIDIA hardware encoder for recording and it rejects this camera's frames
# (hevc_nvenc: "Invalid input pixel format"). An empty list means software encoding.
export QT_FFMPEG_ENCODING_HW_DEVICE_TYPES=

qs -p "$PWD"
