#!/usr/bin/env bash
# usage: kcam-save.sh move|flip|copy SRC DEST    (flips are lossless, via jpegtran)
mode=$1 src=$2 dest=$3
move() { mv -- "$1" "$2.part" && mv -- "$2.part" "$2"; }
flip() { jpegtran -copy all -flip horizontal -trim -outfile "$2.part" "$1" && mv -- "$2.part" "$2"; }
case $mode in
  move) move "$src" "$dest" ;;
  flip) if flip "$src" "$dest"; then rm -f -- "$src"
        else rm -f -- "$dest.part"; move "$src" "$dest"; exit 3; fi ;;   # never lose the shot
  copy) [ -e "$dest" ] && exit 4; flip "$src" "$dest" ;;
  *)    exit 2 ;;
esac
