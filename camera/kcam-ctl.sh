#!/usr/bin/env bash
# usage: kcam-ctl.sh save|restore DEV    or    kcam-ctl.sh set DEV name=value ...
act=$1 dev=$2; shift 2
state="${KCAM_STATE:-${XDG_RUNTIME_DIR:-/tmp}/kurenai-camera.controls}"
ctl() { v4l2-ctl -d "$dev" "$@"; }
rc=0
put() { ctl --set-ctrl="$1" || rc=1; }
apply() {   # manual modes first, then values, automatic modes last
  local kv
  for kv; do case $kv in auto_exposure=1|white_balance_automatic=0) put "$kv" ;; esac; done
  for kv; do case $kv in auto_exposure=*|white_balance_automatic=*) ;; *) put "$kv" ;; esac; done
  for kv; do case $kv in auto_exposure=3|white_balance_automatic=1) put "$kv" ;; esac; done
}
case $act in
  save)    [ -s "$state" ] && exit 0   # a leftover file holds the true originals
           list=$(ctl --list-ctrls | awk '$3 ~ /^\((int|bool|menu)\)$/ {print $1}' | paste -sd,)
           [ -n "$list" ] && ctl --get-ctrl="$list" | sed -E 's/^([a-z_]+): *(-?[0-9]+).*/\1=\2/' > "$state" ;;
  set)     apply "$@" ;;
  restore) [ -s "$state" ] || exit 0
           mapfile -t saved < "$state"
           ctl --set-ctrl=auto_exposure=1 2>/dev/null; ctl --set-ctrl=white_balance_automatic=0 2>/dev/null
           apply "${saved[@]}"
           [ $rc = 0 ] && rm -f "$state" ;;
  *)       exit 2 ;;
esac
exit $rc
