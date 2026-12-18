#!/usr/bin/env bash
# usage: kcam-save.sh move|flip|copy SRC DEST    or    video SRC MIRROR(0|1) (finishes in place)
mode=$1 src=$2 dest=$3
move() { mv -- "$1" "$2.part" && mv -- "$2.part" "$2"; }
flip() { jpegtran -copy all -flip horizontal -trim -outfile "$2.part" "$1" && mv -- "$2.part" "$2"; }
case $mode in
  move) move "$src" "$dest" ;;
  flip) if flip "$src" "$dest"; then rm -f -- "$src"
        else rm -f -- "$dest.part"; move "$src" "$dest"; exit 3; fi ;;   # never lose the shot
  copy) [ -e "$dest" ] && exit 4; flip "$src" "$dest" ;;
  video) # finishing pass: compatible video (Qt writes 4:4:4, which many players refuse), clean audio timing, optional mirror
         vf=format=yuv420p; [ "${3:-0}" = 1 ] && vf=hflip,$vf
         for _ in $(seq 20); do ffprobe -v error "$src" 2>/dev/null && break; sleep 0.5; done
         if ffmpeg -v error -nostdin -y -i "$src" -map 0:v -map '0:a?' -vf "$vf" -fps_mode cfr -r 30 \
              -c:v libx264 -preset veryfast -crf 20 -profile:v high -level 4.0 \
              -af aresample=async=1:first_pts=0 -c:a aac -b:a 160k -movflags +faststart -f mp4 "$src.part"
         then mv -- "$src.part" "$src"; else rm -f -- "$src.part"; exit 3; fi ;;   # the original stays
  *)    exit 2 ;;
esac
