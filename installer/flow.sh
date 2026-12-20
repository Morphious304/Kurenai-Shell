#!/usr/bin/env bash
# KURENAI installer: the screens and the work behind them (sourced by install.sh; not run alone).
# Safety rules this file keeps:
#   * nothing is changed before the review screen has been shown and answered (and --dry-run never changes anything)
#   * packages are installed by `sudo pacman -S --needed`, with pacman's own confirmation; KURENAI never sees a password
#   * AUR packages are never built unless you say so for that one batch
#   * the lock screen is never switched on here (it has its own safe order, docs/LOCK-SCREEN.md)
#   * every change to hyprland.lua is one marked line made by kurenai-ctl, after a backup, and can be removed again

declare -A P_NAME P_TIER P_GROUP P_MIN P_FULL P_HW P_NEEDS P_LABEL P_WHY
declare -A F_GROUP F_MIN F_FULL F_LABEL F_WHY
declare -A SEL_PKG SEL_FEAT SEL_EXTRA STAT
declare -A X_PKG X_WHAT
PKG_IDS=(); FEAT_IDS=(); EXTRA_IDS=(); ADD_PKGS=()
INSTALL_PKGS=1          # 0: only copy KURENAI's files (--no-packages, or switched off in Customize)

load_catalog() {
  local id name tier group min full hw needs label why
  PKG_IDS=(); FEAT_IDS=(); EXTRA_IDS=()
  while IFS='|' read -r id name tier group min full hw needs label why; do
    PKG_IDS+=("$id"); P_NAME[$id]="$name"; P_TIER[$id]="$tier"; P_GROUP[$id]="$group"; P_MIN[$id]="$min"; P_FULL[$id]="$full"
    P_HW[$id]="$hw"; P_NEEDS[$id]="$needs"; P_LABEL[$id]="$label"; P_WHY[$id]="$why"
  done < <(rows "$PKGS")
  local fid fgroup fmin ffull flabel fwhy
  while IFS='|' read -r fid fgroup fmin ffull flabel fwhy; do
    FEAT_IDS+=("$fid"); F_GROUP[$fid]="$fgroup"; F_MIN[$fid]="$fmin"; F_FULL[$fid]="$ffull"; F_LABEL[$fid]="$flabel"; F_WHY[$fid]="$fwhy"
  done < <(rows "$FEATS")
  local xid xpkg xwhat
  while IFS='|' read -r xid xpkg xwhat; do EXTRA_IDS+=("$xid"); X_PKG[$xid]="$xpkg"; X_WHAT[$xid]="$xwhat"; done < <(rows "$EXTRAS")
}

pstat() {   # cached package status
  local p="$1"
  [ -n "${STAT[$p]:-}" ] || STAT[$p]="$(pkg_status "$p")"
  printf '%s' "${STAT[$p]}"
}

pkg_id_of_name() { local id; for id in "${PKG_IDS[@]}"; do [ "${P_NAME[$id]}" = "$1" ] && { echo "$id"; return; }; done; }

# ---- profiles -----------------------------------------------------------------------------------------------------------------
init_selection() {   # init_selection full|minimal
  local prof="$1" id v f
  SEL_PKG=(); SEL_FEAT=(); SEL_EXTRA=()
  for id in "${PKG_IDS[@]}"; do
    if [ "$prof" = minimal ]; then v="${P_MIN[$id]}"; else v="${P_FULL[$id]}"; fi
    case "${P_HW[$id]}" in
      nvidia) [ "$HW_NVIDIA" = 1 ] || v=0 ;;
      fprint) [ "$HW_FPRINT" = 1 ] || v=0 ;;
    esac
    [ "${P_TIER[$id]}" = R ] && v=1
    SEL_PKG[$id]="$v"
  done
  # a machine with no terminal at all gets one (the launcher's Run tab needs it)
  [ "$HAS_TERMINAL" = 1 ] || SEL_PKG[kitty]=1
  for f in "${FEAT_IDS[@]}"; do
    if [ "$prof" = minimal ]; then SEL_FEAT[$f]="${F_MIN[$f]}"; else SEL_FEAT[$f]="${F_FULL[$f]}"; fi
  done
  # wallpaper colours need matugen; without a package manager nothing can be installed, so keep only what can work
  init_extras_default "$prof"
}

pkg_effective() {   # 1 when this package will be (or is) wanted given the features chosen
  local id="$1" n="${P_NEEDS[$1]}"
  [ "${SEL_PKG[$id]:-0}" = 1 ] || { echo 0; return; }
  if [ "$n" != "-" ] && [ "${SEL_FEAT[$n]:-0}" != 1 ]; then echo 0; return; fi
  echo 1
}

init_extras_default() {
  local prof="$1" x pid
  for x in "${EXTRA_IDS[@]}"; do
    SEL_EXTRA[$x]=0
    [ "$prof" = full ] || continue
    pid="$(pkg_id_of_name "${X_PKG[$x]}")"
    if [ "$(pstat "${X_PKG[$x]}")" = installed ] || { [ -n "$pid" ] && [ "$(pkg_effective "$pid")" = 1 ]; }; then SEL_EXTRA[$x]=1; fi
  done
  return 0
}

# ---- the plan: what pacman would do ---------------------------------------------------------------------------------------
PLAN_INSTALL=(); PLAN_HAVE=(); PLAN_AUR=(); PLAN_BAD=()
build_plan() {
  PLAN_INSTALL=(); PLAN_HAVE=(); PLAN_AUR=()
  local id p seen=" "
  if [ "$INSTALL_PKGS" != 1 ] || ! is_arch; then return 0; fi
  for id in "${PKG_IDS[@]}"; do
    [ "$(pkg_effective "$id")" = 1 ] || continue
    p="${P_NAME[$id]}"
    case "$seen" in *" $p "*) continue ;; esac; seen+="$p "
    case "$(pstat "$p")" in
      installed) PLAN_HAVE+=("$p") ;;
      repo)      PLAN_INSTALL+=("$p") ;;
      *)         pkg_provided "$p" && PLAN_HAVE+=("$p") || PLAN_AUR+=("$p") ;;
    esac
  done
  for p in "${ADD_PKGS[@]:-}"; do
    [ -n "$p" ] || continue
    case "$seen" in *" $p "*) continue ;; esac; seen+="$p "
    case "$(pstat "$p")" in
      installed) PLAN_HAVE+=("$p") ;;
      repo)      PLAN_INSTALL+=("$p") ;;
      *)         PLAN_AUR+=("$p") ;;
    esac
  done
  return 0
}

feat_on() { [ "${SEL_FEAT[$1]:-0}" = 1 ]; }
extras_on() { local x o=(); for x in "${EXTRA_IDS[@]}"; do [ "${SEL_EXTRA[$x]:-0}" = 1 ] && o+=("$x"); done; printf '%s\n' "${o[@]:-}" | sed '/^$/d'; }

# ---- the review ----------------------------------------------------------------------------------------------------------------
HYPR_LUA=""
review_text() {
  local prof_name="$1" id p x lst
  HYPR_LUA="$CFG/hypr/hyprland.lua"
  echo "## Profile: $prof_name"
  if [ "$prof_name" = Minimal ]; then echo "-- Small and quiet: no glass, no cursor, no wallpaper colours, reduced motion, still window pictures."
  elif [ "$prof_name" = Full ]; then echo "-- Everything KURENAI offers, with live previews. Nothing is switched on that you cannot undo."
  else echo "-- Your own choices."; fi
  echo
  echo "## 1. Packages"
  if ! is_arch; then
    echo "!! This is not Arch (or pacman is missing): no packages will be installed. KURENAI's files are still copied."
  elif [ "$INSTALL_PKGS" != 1 ]; then
    echo "-- Package installation is switched off: only KURENAI's files are copied."
  else
    if [ "${#PLAN_INSTALL[@]}" -gt 0 ]; then
      echo "To install with pacman (${#PLAN_INSTALL[@]}):"
      for p in "${PLAN_INSTALL[@]}"; do
        id="$(pkg_id_of_name "$p")"
        printf '   + %-26s %s\n' "$p" "$([ -n "$id" ] && echo "${P_WHY[$id]}" || echo "added by you")"
      done
      echo
      echo "-- Command:  sudo pacman -S --needed ${PLAN_INSTALL[*]}"
      echo "-- sudo asks for YOUR password (KURENAI never sees it) and pacman shows its own list and asks again before it installs."
    else
      echo "Nothing to install from the repositories."
    fi
    if [ "${#PLAN_HAVE[@]}" -gt 0 ]; then echo; echo "Already installed (${#PLAN_HAVE[@]}): ${PLAN_HAVE[*]}"; fi
    if [ "${#PLAN_AUR[@]}" -gt 0 ]; then
      echo
      echo "!! Not in your enabled repositories (${#PLAN_AUR[@]}): ${PLAN_AUR[*]}"
      echo "-- Probably AUR packages (or a repository you have not enabled). They are NOT installed automatically."
      local h; h="$(aur_helper)"
      if [ -n "$h" ]; then echo "-- You have $h: after the rest is done you are asked once whether to hand them to it (read each PKGBUILD first)."
      else echo "-- No AUR helper found. Read each PKGBUILD at https://aur.archlinux.org/packages/NAME and build them yourself, or skip them."; fi
      echo "-- Everything keeps working without them; the one feature each belongs to just stays unavailable."
    fi
  fi
  echo
  echo "## 2. Files (always, after a backup)"
  echo "-- Backup of ~/.config/hypr and ~/.config/quickshell goes to ~/.local/share/kurenai/backups/<time>."
  echo "   ~/.config/quickshell/kurenai  kurenai-lock  kurenai-settings   (the shell, the lock screen, the Settings app)"
  echo "   ~/.config/hypr/kurenai*.lua                                    (modules; yours are kept, new versions saved as .new)"
  echo "   ~/.local/bin/kurenai-ctl kurenai-conf kurenai-hypr ...         (the tools)"
  echo "   ~/.local/share/kurenai/                                        (templates, cursor theme, your launcher data)"
  echo "   ~/.config/rofi/themes/kurenai.rasi                             (Rofi's own config is never touched)"
  [ -e "$CFG/quickshell/kurenai/shell.qml" ] && echo "!! KURENAI is already installed here: the old files are moved aside (not deleted) and replaced."
  echo
  echo "## 3. Switched on after the files are in place"
  local any=0 f
  for f in "${FEAT_IDS[@]}"; do
    case "$f" in reduce|live|glass) continue ;; esac
    if feat_on "$f"; then any=1; printf '   * %s\n' "${F_LABEL[$f]}"; fi
  done
  [ "$any" = 0 ] && echo "   (nothing: you can switch each on later with kurenai-ctl)"
  if [ ! -e "$HYPR_LUA" ]; then echo "!! There is no $HYPR_LUA yet: the steps that edit it are skipped. Start Hyprland once, then run: bash install.sh --upgrade"; fi
  if [ -z "${WAYLAND_DISPLAY:-}" ] && [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    echo "-- You are not inside a Hyprland session, so the key-clash check and starting the shell are skipped; the installer says what to run later."
  fi
  if feat_on notif; then echo "-- Notifications: a running mako / dunst / swaync is stopped and remembered (undo: kurenai-ctl notif-restore)."; fi
  echo
  echo "## 4. Look and performance"
  if feat_on reduce; then echo "   * Reduce motion: ON  (shell fades and Hyprland animations off)"; else echo "   * Reduce motion: off (normal animations)"; fi
  if feat_on live; then echo "   * Live window pictures: ON"; else echo "   * Live window pictures: off (still pictures)"; fi
  if feat_on wallcolors; then echo "   * Wallpaper colours: ON  (needs matugen; kurenai-ctl theme on)"; else echo "   * Wallpaper colours: off (the built-in vermilion palette)"; fi
  if feat_on cursor; then echo "   * Sumi cursor: ON  (one marked line in hyprland.lua)"; else echo "   * Sumi cursor: off"; fi
  if feat_on fastfetch; then echo "   * fastfetch look: ON  (your own config.jsonc is saved first; undo: kurenai-fastfetch uninstall)"; else echo "   * fastfetch look: off"; fi
  if feat_on glass; then echo "   * Glass: asked about at the very end, on its own, because it is experimental"; else echo "   * Glass: off"; fi
  lst="$(extras_on | tr '\n' ' ')"
  if [ -n "${lst// /}" ]; then
    echo
    echo "## 5. App colours to attach"
    for x in $lst; do printf '   * %-10s %s (backup first; undo: kurenai-ctl theme extra %s off)\n' "$x" "${X_WHAT[$x]}" "$x"; done
  fi
  echo
  echo "## Never done by this installer"
  echo "-- Your hyprland.lua is never replaced (only the single marked lines above are added)."
  echo "-- The lock screen is not switched on: that has its own safe order (docs/LOCK-SCREEN.md)."
  echo "-- No password is stored, nothing is sent anywhere, nothing is deleted (old files are moved aside)."
}

# ---- screens ------------------------------------------------------------------------------------------------------------------
screen_mode() {
  local have_now="$1"
  MENU_LABEL=("Upgrade or repair" "New install" "Check my setup" "Remove KURENAI" "Quit")
  MENU_DESC=(
    "Keeps your settings, refreshes every file, repairs broken state files and runs the health check. Asks nothing. If KURENAI is not installed yet it carries on as a new install."
    "Pick Full, Minimal or your own choices. You see every package and every change first, and nothing happens until you confirm."
    "Read-only: runs the health check and lists which packages are missing. Changes nothing."
    "Undo everything KURENAI added (your files stay, KURENAI's are moved aside). Asks first."
    "Leave without changing anything."
  )
  MENU_START=$([ "$have_now" = 1 ] && echo 0 || echo 1)
  CRUMB="Welcome"
  local hint
  if [ "$have_now" = 1 ]; then hint="A KURENAI install was found on this account."; else hint="No KURENAI install was found on this account."; fi
  tui_menu "What would you like to do?" "$hint" || return 1
  MODE_PICK="$REPLY"
}

screen_profile() {
  MENU_LABEL=("Full" "Minimal" "Customize")
  MENU_DESC=(
    "Everything: wallpaper colours, the Sumi cursor, live window pictures, all optional tools, app colours for the apps you have. Glass is offered at the end, separately."
    "Small and quiet: the shell, fonts, Rofi, clipboard and brightness. No glass, no cursor, no wallpaper colours, motion reduced, still window pictures."
    "Start from either and choose every package, feature and extra yourself."
  )
  MENU_START=0
  CRUMB="New install  $G_ARROW  Profile"
  tui_menu "How much do you want?" "You can change any of this later in Settings or with kurenai-ctl." || return 1
  case "$REPLY" in 0) PROFILE=full ;; 1) PROFILE=minimal ;; 2) PROFILE=custom ;; esac
}

screen_custom_base() {
  MENU_LABEL=("Start from Full" "Start from Minimal")
  MENU_DESC=("Everything is ticked; untick what you do not want." "Only the essentials are ticked; tick what you want to add.")
  MENU_START=0
  CRUMB="New install  $G_ARROW  Customize"
  tui_menu "Where should the choices start?" "" || return 1
  if [ "$REPLY" = 0 ]; then BASE=full; else BASE=minimal; fi
}

screen_custom_packages() {
  CK_ID=(); CK_LABEL=(); CK_DESC=(); CK_STATE=(); CK_LOCK=(); CK_GROUP=(); CK_NOTE=()
  local id st note
  CK_ID+=("__pkgs"); CK_LABEL+=("Install packages with pacman"); CK_STATE+=("$INSTALL_PKGS"); CK_LOCK+=(0); CK_GROUP+=("Packages")
  CK_DESC+=("Off: only KURENAI's own files are copied and you install the packages yourself. On: the ticked ones below are installed after you confirm."); CK_NOTE+=("")
  for id in "${PKG_IDS[@]}"; do
    st="$(pstat "${P_NAME[$id]}")"; note=""
    case "$st" in installed) note="installed" ;; other) note="not in your repos (AUR?)" ;; esac
    [ "${P_NEEDS[$id]}" != "-" ] && note="${note:+$note, }for: ${F_LABEL[${P_NEEDS[$id]}]}"
    case "${P_HW[$id]}" in nvidia) note="${note:+$note, }NVIDIA machines" ;; fprint) note="${note:+$note, }needs a reader" ;; esac
    CK_ID+=("$id"); CK_LABEL+=("$(printf '%-24s %s' "${P_NAME[$id]}" "")"); CK_STATE+=("${SEL_PKG[$id]:-0}")
    case "${P_TIER[$id]}" in
      R) CK_LOCK+=(1); CK_GROUP+=("Required"); [ -n "$note" ] || note="needed" ;;
      *) CK_LOCK+=(0); CK_GROUP+=("${P_GROUP[$id]}") ;;
    esac
    CK_DESC+=("${P_LABEL[$id]}: ${P_WHY[$id]}"); CK_NOTE+=("$note")
  done
  CRUMB="New install  $G_ARROW  Customize  $G_ARROW  Packages"
  tui_checks "Packages" "Space ticks or unticks. 'installed' ones are skipped by pacman anyway. Names are checked against YOUR repositories." || return 1
  local i
  for i in "${!CK_ID[@]}"; do
    if [ "${CK_ID[i]}" = "__pkgs" ]; then INSTALL_PKGS="${CK_STATE[i]}"; else SEL_PKG[${CK_ID[i]}]="${CK_STATE[i]}"; fi
  done
}

screen_custom_features() {
  CK_ID=(); CK_LABEL=(); CK_DESC=(); CK_STATE=(); CK_LOCK=(); CK_GROUP=(); CK_NOTE=()
  local f
  for f in "${FEAT_IDS[@]}"; do
    CK_ID+=("$f"); CK_LABEL+=("${F_LABEL[$f]}"); CK_DESC+=("${F_WHY[$f]}"); CK_STATE+=("${SEL_FEAT[$f]:-0}"); CK_LOCK+=(0); CK_GROUP+=("${F_GROUP[$f]}"); CK_NOTE+=("")
  done
  CRUMB="New install  $G_ARROW  Customize  $G_ARROW  Features"
  tui_checks "What to switch on" "Each switch-on is one reversible step made by kurenai-ctl, after a backup. The lock screen is never switched on here." || return 1
  local i
  for i in "${!CK_ID[@]}"; do SEL_FEAT[${CK_ID[i]}]="${CK_STATE[i]}"; done
}

screen_custom_extras() {
  CK_ID=(); CK_LABEL=(); CK_DESC=(); CK_STATE=(); CK_LOCK=(); CK_GROUP=(); CK_NOTE=()
  local x st note
  for x in "${EXTRA_IDS[@]}"; do
    st="$(pstat "${X_PKG[$x]}")"; note=""
    [ "$st" = installed ] && note="installed" || note="not installed"
    CK_ID+=("$x"); CK_LABEL+=("$x"); CK_DESC+=("${X_WHAT[$x]}. The app's own config is backed up first; undo with: kurenai-ctl theme extra $x off"); CK_STATE+=("${SEL_EXTRA[$x]:-0}"); CK_LOCK+=(0); CK_GROUP+=("Make these apps follow the shell colours"); CK_NOTE+=("$note")
  done
  CRUMB="New install  $G_ARROW  Customize  $G_ARROW  App colours"
  tui_checks "App colours" "Only attach apps you use. Firefox is not listed: its theme is opt-in (kurenai-ctl theme extra firefox on)." || return 1
  local i
  for i in "${!CK_ID[@]}"; do SEL_EXTRA[${CK_ID[i]}]="${CK_STATE[i]}"; done
}

screen_custom_add() {
  [ "$TUI_PLAIN" = 1 ] || { CRUMB="New install  $G_ARROW  Customize  $G_ARROW  Your own packages"; tui_header; printf '\e[K\n  %s%sAdd packages of your own%s\e[K\n' "$C_B" "$C_BONE" "$C_R"; printf '  %sType names separated by spaces (for example: ripgrep fd). They are checked against your repositories. Empty line = done.%s\e[K\n\e[J' "$C_DIM" "$C_R"; }
  local line n added=0
  while :; do
    tui_ask "Packages to add (empty = done):"; line="$REPLY"
    [ -n "${line// /}" ] || break
    for n in $line; do
      if ! valid_pkg_name "$n"; then echo "  skipped '$n': not a valid package name"; continue; fi
      case "$(pstat "$n")" in
        installed) echo "  $n is already installed" ;;
        repo) ADD_PKGS+=("$n"); echo "  added $n" ;;
        *) ADD_PKGS+=("$n"); echo "  added $n (not in your repositories: it will be listed as an AUR candidate)" ;;
      esac
    done
    [ "$TUI_PLAIN" = 1 ] || sleep 0.4
  done
  return 0
}

# ---- doing it ----------------------------------------------------------------------------------------------------------------
say()  { printf '%s\n' "$*"; }
step() { printf '\n%s%s[%s]%s %s\n' "$C_ACCT" "$C_B" "$1" "$C_R" "$2"; }
okm()  { printf '  %s%s%s %s\n' "$C_OK" "$G_OKM" "$C_R" "$*"; }
warn() { printf '  %s!%s %s\n' "$C_WARN" "$C_R" "$*"; }
bad()  { printf '  %s%s%s %s\n' "$C_BAD" "$G_NO" "$C_R" "$*"; }

DONE_NOTES=()   # things to tell the person at the end
note_later() { DONE_NOTES+=("$*"); }

run_deploy() {
  bash "$SRC/installer/deploy.sh"
}

ctl() { "$BIN/kurenai-ctl" "$@"; }

in_session() { [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && have hyprctl; }

hypr_errors() {   # prints config errors (empty = none or unreadable)
  in_session || return 0
  hyprctl configerrors 2>/dev/null | sed '/^[[:space:]]*$/d'
}

install_packages() {
  [ "${#PLAN_INSTALL[@]}" -gt 0 ] || { okm "no packages to install from the repositories"; return 0; }
  say "  running: sudo pacman -S --needed ${PLAN_INSTALL[*]}"
  if ! have sudo; then bad "sudo not found. Run as root yourself: pacman -S --needed ${PLAN_INSTALL[*]}"; return 1; fi
  if sudo pacman -S --needed "${PLAN_INSTALL[@]}"; then
    okm "packages installed"; INSTALLED_NOW=("${PLAN_INSTALL[@]}"); return 0
  fi
  bad "pacman did not finish (cancelled, a package was not found, or the package database is out of date)"
  say "     If it says 'target not found', your package database may be old. Update it the normal way first:  sudo pacman -Syu"
  return 1
}

install_aur() {
  [ "${#PLAN_AUR[@]}" -gt 0 ] || return 0
  local h; h="$(aur_helper)"
  say "  Not in your repositories: ${PLAN_AUR[*]}"
  if [ -z "$h" ]; then
    say "  No AUR helper found. Read the PKGBUILD of each, then build by hand:"
    local p; for p in "${PLAN_AUR[@]}"; do say "     https://aur.archlinux.org/packages/$p"; done
    note_later "AUR packages you may want: ${PLAN_AUR[*]}"
    return 0
  fi
  say "  $h is installed. It builds software from the AUR; read each PKGBUILD it shows you before you accept."
  say "  If your helper is set to skip that review, answer no and install them by hand."
  if [ "$YES" = 1 ]; then say "  (--yes does not cover AUR builds: skipped)"; note_later "AUR packages not installed: ${PLAN_AUR[*]}  ($h -S --needed ${PLAN_AUR[*]})"; return 0; fi
  if tui_confirm "  Hand ${#PLAN_AUR[@]} package(s) to $h now?" n; then
    if "$h" -S --needed "${PLAN_AUR[@]}"; then okm "AUR packages installed"; INSTALLED_NOW+=("${PLAN_AUR[@]}")
    else bad "$h did not finish"; note_later "AUR packages not installed: ${PLAN_AUR[*]}"; fi
  else
    note_later "AUR packages not installed: ${PLAN_AUR[*]}   ($h -S --needed ${PLAN_AUR[*]})"
  fi
}

apply_settings() {
  local conf="$BIN/kurenai-conf"
  [ -x "$conf" ] || return 0
  if feat_on reduce; then "$conf" set reduceMotion true >/dev/null && okm "reduce motion: on" || warn "could not set reduceMotion"; fi
  if ! feat_on live; then
    "$conf" set previewLive false >/dev/null 2>&1; "$conf" set overviewLive false >/dev/null 2>&1; okm "window pictures: still (live video off)"
  fi
  return 0
}

enable_hooks() {
  local lua="$CFG/hypr/hyprland.lua" errs
  if [ ! -e "$lua" ]; then warn "no hyprland.lua yet: skipping the steps that edit it"; note_later "Start Hyprland once so it has a hyprland.lua, then run: bash install.sh --upgrade  and  kurenai-ctl enable && kurenai-ctl enable-binds && kurenai-ctl enable-autostart"; return 0; fi
  if feat_on hook_theme; then
    local base new; base="$(hypr_errors)"       # errors that were already there are not blamed on KURENAI
    if ctl enable >/dev/null 2>&1; then
      errs="$(hypr_errors)"
      new="$(comm -13 <(printf '%s\n' "$base" | sort -u) <(printf '%s\n' "$errs" | sort -u) | sed '/^$/d')"
      if [ -n "$new" ]; then bad "Hyprland reports new config errors after the appearance line; taking it out again"; printf '%s\n' "$new" | head -5 | sed 's/^/       /'; ctl disable >/dev/null 2>&1; note_later "The appearance module was NOT left on (config errors). See: hyprctl configerrors, then kurenai-ctl enable"
      else okm "appearance module on (one marked line in hyprland.lua)"; fi
    else warn "kurenai-ctl enable did not finish: run it by hand to see why"; fi
  fi
  if feat_on hook_binds; then
    if in_session; then
      if ctl binds-check >/dev/null 2>&1; then
        ctl enable-binds >/dev/null 2>&1 && okm "keybinds on (no clashes found)" || warn "could not add the keybinds line"
      else
        warn "the key-clash check did not pass (a clash, or the binds could not be read): keybinds NOT switched on"
        note_later "Keybind clashes: run  kurenai-ctl binds-check  , edit ~/.config/hypr/kurenai-binds.lua, then  kurenai-ctl enable-binds"
      fi
    else
      warn "not inside Hyprland: cannot check for key clashes, so the keybinds are left off"
      note_later "Keybinds: inside Hyprland run  kurenai-ctl binds-check && kurenai-ctl enable-binds"
    fi
  fi
  if feat_on autostart; then ctl enable-autostart >/dev/null 2>&1 && okm "starts with the session (one marked line)" || warn "could not add the autostart line"; fi
  if feat_on hook_binds || feat_on hook_theme; then
    errs="$(hypr_errors)"
    [ -z "$errs" ] || { warn "Hyprland reports config errors:"; printf '%s\n' "$errs" | head -5 | sed 's/^/       /'; note_later "Check: hyprctl configerrors   (undo any hook with kurenai-ctl disable / disable-binds / disable-autostart)"; }
  fi
  return 0
}

enable_notif() {
  feat_on notif || return 0
  local out; out="$(ctl notif-takeover 2>&1)" && okm "notifications: $(printf '%s\n' "$out" | head -1)" || warn "notifications takeover did not finish"
}

enable_look() {
  if feat_on wallcolors; then
    if have matugen || [ "$(pstat matugen)" = installed ]; then
      if ctl theme on >/dev/null 2>&1; then okm "wallpaper colours on"; else warn "wallpaper colours could not be switched on yet (set a wallpaper first, then: kurenai-ctl theme on)"; note_later "Wallpaper colours: set a wallpaper, then kurenai-ctl theme on"; fi
    else warn "matugen is not installed: wallpaper colours skipped"; note_later "Wallpaper colours need matugen, then: kurenai-ctl theme on"; fi
  fi
  if feat_on cursor; then
    if [ -e "$CFG/hypr/hyprland.lua" ]; then ctl enable-cursor >/dev/null 2>&1 && okm "Sumi cursor on" || warn "cursor could not be switched on: run kurenai-ctl enable-cursor to see why"
    else warn "no hyprland.lua yet: cursor skipped"; note_later "Cursor: kurenai-ctl enable-cursor"; fi
  fi
  if feat_on fastfetch; then
    if "$BIN/kurenai-fastfetch" install --yes >/dev/null 2>&1; then okm "fastfetch look installed (kurenai-fastfetch status)"
    else warn "fastfetch look could not be installed: run kurenai-fastfetch install to see why"; note_later "fastfetch look: kurenai-fastfetch install"; fi
  fi
  local x
  for x in $(extras_on); do
    if ctl theme extra "$x" on >/dev/null 2>&1; then okm "app colours: $x attached"; else warn "app colours: $x could not be attached (kurenai-ctl theme extra $x on shows why)"; fi
  done
  return 0
}

start_shell() {
  feat_on start || return 0
  if [ -z "${WAYLAND_DISPLAY:-}" ]; then warn "not inside a graphical session: not starting the shell"; note_later "Start it from Hyprland:  kurenai-ctl start"; return 0; fi
  ctl start >/dev/null 2>&1 && okm "shell started" || warn "the shell did not start: try kurenai-ctl debug"
}

glass_step() {
  feat_on glass || return 0
  echo
  say "${C_WARN}Glass (experimental)${C_R}"
  say "  The first version of this module froze the author's whole machine. The current one loads the plugin only after Hyprland has"
  say "  started, and switches itself off if a start with glass does not survive 30 seconds. It still builds a third-party plugin"
  say "  from source on your machine (hyprpm add https://github.com/hyprnux/hyprglass)."
  if ! have hyprpm; then warn "hyprpm not found (it comes with Hyprland): glass skipped"; note_later "Glass: see docs/GLASS.md"; return 0; fi
  if [ "$YES" = 1 ] || [ "$DRY" = 1 ] || ! tui_confirm "  Set glass up now?" n; then note_later "Glass: not set up. When you want it: see docs/GLASS.md"; return 0; fi
  say "  running: hyprpm update && hyprpm add https://github.com/hyprnux/hyprglass && hyprpm enable hyprglass"
  if hyprpm update && hyprpm add https://github.com/hyprnux/hyprglass && hyprpm enable hyprglass; then
    ctl enable-glass && okm "glass on (check: kurenai-ctl glass-status)" || warn "kurenai-ctl enable-glass did not finish"
  else bad "hyprpm did not finish. Nothing was switched on. See docs/GLASS.md"; note_later "Glass: hyprpm failed; see docs/GLASS.md"; fi
}

prev_receipt() { grep -m1 "^$1=" "$STATE/install.conf" 2>/dev/null | cut -d= -f2-; }

write_receipt() {   # what this run did, for you and for a later upgrade (an upgrade keeps the profile and features of the install it refreshes)
  local mode="$1" profile="$2" f="$STATE/install.conf" rev="" keep=""
  mkdir -p "$STATE"
  if [ "$mode" = upgrade ] && [ -r "$f" ]; then profile="$(prev_receipt profile)"; profile="${profile:-unknown}"; keep="$(grep '^feature=' "$f" 2>/dev/null || true)"; fi
  have git && [ -d "$SRC/.git" ] && rev="$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || true)"
  {
    echo "# written by install.sh. Only informs you; nothing reads it to decide anything."
    echo "date=$(date -Iseconds)"
    echo "mode=$mode"
    echo "profile=$profile"
    [ -n "$rev" ] && echo "source_rev=$rev"
    echo "packages_installed_by_installer=${INSTALLED_NOW[*]:-}"
    if [ "$mode" = upgrade ]; then [ -z "$keep" ] || printf '%s\n' "$keep"
    else local f2; for f2 in "${FEAT_IDS[@]}"; do [ "${SEL_FEAT[$f2]:-0}" = 1 ] && printf 'feature=%s\n' "$f2"; done; fi
    true
  } > "$f.tmp" && mv "$f.tmp" "$f"
}

# ---- upgrade / repair -----------------------------------------------------------------------------------------------------
repair_state() {
  local f ts="$(date +%Y%m%d-%H%M%S)" moved=0 judge=""; REPAIRED=0
  have python3 && judge=py; [ -z "$judge" ] && have jq && judge=jq
  [ -n "$judge" ] || { warn "no python3 or jq: skipped the check of your saved state files"; return 0; }
  local -A defaults
  defaults["$STATE/launcher.json"]='{
  "favorites": [],
  "recent": [],
  "primeFavorites": [],
  "primeRecent": []
}'
  defaults["$STATE/runhistory.json"]='{
  "commands": []
}'
  defaults["$STATE/palette.json"]='{
  "enabled": false
}'
  defaults["${CFG}/kurenai/settings.json"]=''
  for f in "${!defaults[@]}"; do
    [ -e "$f" ] || continue
    if [ "$judge" = py ]; then python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$f" 2>/dev/null && continue
    else jq -e . "$f" >/dev/null 2>&1 && continue; fi
    mkdir -p "$STATE/replaced-$ts"; mv "$f" "$STATE/replaced-$ts/corrupt-$(basename "$f")"
    if [ -n "${defaults[$f]}" ]; then ( umask 077; printf '%s\n' "${defaults[$f]}" > "$f" ); fi
    bad "$(basename "$f") was not valid JSON: the broken copy is in $STATE/replaced-$ts/, a fresh one was made"; moved=1; REPAIRED=1
  done
  [ "$moved" = 1 ] || okm "saved state files are readable"
}

shell_running() { pgrep -f '(qs|quickshell) .*-c kurenai$' >/dev/null 2>&1 || pgrep -f '(qs|quickshell) -n -d -c kurenai$' >/dev/null 2>&1; }

missing_report() {   # packages the shell wants that are not installed (read-only)
  is_arch || return 0
  local id p st out="" minimal=0
  [ "$(prev_receipt profile)" = Minimal ] && minimal=1
  for id in "${PKG_IDS[@]}"; do
    case "${P_TIER[$id]}" in R|F) ;; *) continue ;; esac
    [ "$minimal" = 1 ] && [ "${P_MIN[$id]}" != 1 ] && continue
    p="${P_NAME[$id]}"; st="$(pstat "$p")"
    [ "$st" = installed ] || pkg_provided "$p" || out+="$p "
  done
  printf '%s' "$out"
}

do_upgrade() {
  CRUMB=""; tui_end
  step "1/4" "Refreshing KURENAI's files (backup first)"
  run_deploy || { bad "the file step failed: nothing else was changed. Your backup is in $STATE/backups"; return 1; }
  step "2/4" "Repairing saved state"
  repair_state
  step "3/4" "Health check"
  local out nfail nwarn
  out="$(ctl validate 2>&1 || true)"
  nfail="$(printf '%s\n' "$out" | grep -c '\[FAIL\]' || true)"; nwarn="$(printf '%s\n' "$out" | grep -c '\[warn\]' || true)"
  printf '%s\n' "$out" | grep -E '\[FAIL\]|\[warn\]' | head -12 | sed 's/^/  /'
  [ "$nfail" = 0 ] && okm "no failures ($nwarn warning(s))" || bad "$nfail failure(s): see: kurenai-ctl validate"
  step "4/4" "Restarting the shell if it is running"
  if [ "$NO_RESTART" = 1 ]; then say "  (--no-restart: left as it is)"
  elif shell_running; then ctl restart >/dev/null 2>&1 && okm "restarted" || warn "restart did not finish: kurenai-ctl debug"
  else say "  the shell is not running: nothing to restart"; fi
  local miss; miss="$(missing_report)"
  [ -z "$miss" ] || { echo; warn "packages KURENAI wants that are missing: $miss"; say "     Install them with:  sudo pacman -S --needed $miss"; }
  INSTALLED_NOW=(); SEL_FEAT=()
  write_receipt upgrade existing
  echo
  if [ "${REPAIRED:-0}" = 1 ]; then say "${C_OK}Upgrade finished.${C_R} Everything that was readable was kept; the files named above were reset (broken copies saved)."
  else say "${C_OK}Upgrade finished.${C_R} Your settings, launcher data and colours were left as they were."; fi
  [ -e "$CFG/hypr/kurenai-binds.lua.new" ] && say "  A newer kurenai-binds.lua was saved as kurenai-binds.lua.new (yours is kept): diff the two for new keys."
  return 0
}

# ---- new install ----------------------------------------------------------------------------------------------------------
do_install() {
  local prof_name="$1"
  CRUMB=""; tui_end
  INSTALLED_NOW=()
  step "1/6" "Packages"
  if ! is_arch; then warn "not an Arch system (or no pacman): skipping packages"
  elif [ "$INSTALL_PKGS" != 1 ]; then say "  switched off: only KURENAI's files are copied"
  else
    install_packages || { if [ "$YES" = 1 ] || ! tui_confirm "  Carry on and copy KURENAI's files anyway?" n; then bad "stopped. Nothing else was changed."; return 1; fi; }
    install_aur
  fi
  step "2/6" "Copying KURENAI's files (backup first)"
  run_deploy || { bad "the file step failed: the rest was not done. Your backup is in $STATE/backups"; return 1; }
  step "3/6" "Settings for this profile"
  apply_settings
  step "4/6" "Switching things on"
  enable_hooks
  enable_notif
  enable_look
  step "5/6" "Starting"
  start_shell
  step "6/6" "Health check"
  local out; out="$(ctl validate 2>&1 || true)"
  printf '%s\n' "$out" | grep -E '\[FAIL\]' | head -8 | sed 's/^/  /'
  if printf '%s\n' "$out" | grep -q '\[FAIL\]'; then warn "some checks failed: kurenai-ctl validate shows the full report"; else okm "no failures"; fi
  glass_step
  write_receipt new "$prof_name"
  return 0
}

final_notes() {
  echo
  say "${C_OK}${C_B}Done.${C_R}"
  local n; for n in "${DONE_NOTES[@]:-}"; do [ -n "$n" ] && say "  ${C_WARN}*${C_R} $n"; done
  cat <<EOF

  Next:
    kurenai-ctl validate        the health check (put $BIN on your PATH if this says "not found")
    kurenai-ctl debug           run the shell in the foreground with live logs (Ctrl+C quits)
    kurenai-settings            the Settings app (also in Rofi and the launcher)
    bash bin/kurenai-camera install    the optional camera app, from this folder (docs/CAMERA.md)

  The lock screen is NOT switched on. When you want it, in this order (docs/LOCK-SCREEN.md):
    1. kurenai-ctl lock-preview   2. kurenai-ctl enable-lock && kurenai-ctl lock-start
    3. open a second TTY (Ctrl+Alt+F3) and stay logged in, THEN  kurenai-ctl lock

  Undo anything:  kurenai-ctl rollback   (everything)   or run  bash install.sh  and pick "Remove KURENAI".
  A receipt of this run: $STATE/install.conf
EOF
  case ":$PATH:" in *":$BIN:"*) ;; *) say "  (note: $BIN is not on your PATH; use the full path, or add it in your shell profile)";; esac
}

# ---- the Customize hub -----------------------------------------------------------------------------------------------------
# Packages the chosen features need are ticked for you (switching glass on ticks its build tools, and so on).
sync_feature_pkgs() {
  local id n
  for id in "${PKG_IDS[@]}"; do
    n="${P_NEEDS[$id]}"; [ "$n" != "-" ] || continue
    [ "${SEL_FEAT[$n]:-0}" = 1 ] && SEL_PKG[$id]=1
  done
  return 0
}

count_pkgs() { local id c=0; for id in "${PKG_IDS[@]}"; do [ "$(pkg_effective "$id")" = 1 ] && c=$((c + 1)); done; echo "$((c + ${#ADD_PKGS[@]}))"; }
count_feats() { local f c=0; for f in "${FEAT_IDS[@]}"; do [ "${SEL_FEAT[$f]:-0}" = 1 ] && c=$((c + 1)); done; echo "$c"; }
count_extras() { local x c=0; for x in "${EXTRA_IDS[@]}"; do [ "${SEL_EXTRA[$x]:-0}" = 1 ] && c=$((c + 1)); done; echo "$c"; }

# returns 0 = go to the review, 1 = back
screen_custom_hub() {
  local last=0
  while :; do
    MENU_LABEL=("Packages               $(count_pkgs) selected" "What to switch on       $(count_feats) of ${#FEAT_IDS[@]} on" "App colours            $(count_extras) apps" "Add your own packages   ${#ADD_PKGS[@]} added" "Review and install" "Back")
    MENU_DESC=(
      "Required, recommended and optional packages, each with why it is there. Names are checked against your repositories."
      "Appearance module, keybinds, notifications, autostart, wallpaper colours, cursor, glass, reduced motion, live window pictures."
      "Which apps (kitty, GTK, Qt, btop, yazi ...) follow the shell colours."
      "Anything else you want pacman to install along the way."
      "See every package and every change in one list. Nothing happens until you confirm there."
      "Go back to the profile choice."
    )
    MENU_START="$last"; CRUMB="New install  $G_ARROW  Customize"
    tui_menu "Customize" "Pick a section, change what you like, then choose Review and install." || return 1
    last="$REPLY"
    case "$REPLY" in
      0) screen_custom_packages || true ;;
      1) screen_custom_features || true; sync_feature_pkgs ;;
      2) screen_custom_extras || true ;;
      3) screen_custom_add ;;
      4) return 0 ;;
      5) return 1 ;;
    esac
  done
}
