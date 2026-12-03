#!/usr/bin/env bash
# KURENAI installer. Run it from the unpacked folder:   bash install.sh
#
#   First screen:  Upgrade or repair   (asks nothing)   |   New install   (Full, Minimal or Customize)
#   Nothing is installed or changed until you have seen the full list of packages and changes and confirmed it.
#
# The work lives in installer/:  tui.sh (the screens)  catalog.sh (what can be installed)  flow.sh (the steps)  deploy.sh (copies files).
# No `set -e` here on purpose: the screens use many "test && do" lines. deploy.sh, which copies files, does run with set -euo pipefail.
set -u -o pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN="$HOME/.local/bin"
STATE="${XDG_DATA_HOME:-$HOME/.local/share}/kurenai"

YES=0; DRY=0; NO_RESTART=0
MODE_FLAG=""; PROFILE=""; MODE_PICK=""; BASE=full
INSTALLED_NOW=(); DONE_NOTES=()
LIST_ONLY=0

usage() {
  cat <<'EOF'
KURENAI installer

  bash install.sh                 the menu: Upgrade or repair, or New install (Full / Minimal / Customize)

Skip the menu (for scripts, or if you already know what you want):
  --upgrade        refresh the files, repair saved state, health check. Asks nothing.
                   If no KURENAI install is found it carries on as a new install.
  --new            new install; shows the menu for the profile
  --full           new install, everything
  --minimal        new install, small and quiet (no glass, no cursor, no wallpaper colours, reduced motion)
  --custom         new install, choose each package and feature (needs a terminal)
  --check          read-only: health check and missing packages
  --remove         undo KURENAI (kurenai-ctl rollback), asks first

Options:
  --dry-run        show exactly what would happen and change nothing
  --yes, -y        do not ask KURENAI's own confirmation (pacman still asks its own question; AUR builds and glass
                   are never covered by this)
  --no-packages    never run a package manager: only copy KURENAI's files
  --no-restart     (upgrade) do not restart a running shell
  --plain          numbered prompts instead of the full-screen view (also used automatically without a terminal)
  --list-packages  print every package the installer knows, with this machine's status, and exit
  -h, --help       this text

Environment: NO_COLOR=1 for no colours.  KURENAI_FORCE=1 skips the "screen is locked" guard.
Never run it as root: it installs into your own home. (KURENAI_ALLOW_ROOT=1 overrides, for containers.)
EOF
}

die() { printf 'install.sh: %s\n' "$*" >&2; exit 2; }

INSTALL_PKGS=1; TUI_PLAIN=0
while [ $# -gt 0 ]; do
  case "$1" in
    --upgrade)  MODE_FLAG=upgrade ;;
    --new)      MODE_FLAG=new ;;
    --full)     MODE_FLAG=new; PROFILE=full ;;
    --minimal)  MODE_FLAG=new; PROFILE=minimal ;;
    --custom)   MODE_FLAG=new; PROFILE=custom ;;
    --check)    MODE_FLAG=check ;;
    --remove)   MODE_FLAG=remove ;;
    --dry-run)  DRY=1 ;;
    --yes|-y)   YES=1 ;;
    --no-packages) INSTALL_PKGS=0 ;;
    --no-restart)  NO_RESTART=1 ;;
    --plain)    TUI_PLAIN=1 ;;
    --list-packages) LIST_ONLY=1 ;;
    -h|--help)  usage; exit 0 ;;
    *) usage >&2; die "unknown option: $1" ;;
  esac
  shift
done

[ "$(id -u)" = 0 ] && [ "${KURENAI_ALLOW_ROOT:-0}" != 1 ] && die "do not run this as root: KURENAI installs into your own home folder. Run it as your normal user (it asks for sudo only to install packages)."
for f in tui catalog flow; do [ -r "$SRC/installer/$f.sh" ] || die "installer/$f.sh not found next to install.sh. Run it from the unpacked KURENAI folder."; done
[ -f "$SRC/quickshell/kurenai/shell.qml" ] || die "this does not look like the KURENAI folder (quickshell/kurenai/shell.qml is missing)."

# shellcheck source=installer/tui.sh
. "$SRC/installer/tui.sh"
. "$SRC/installer/catalog.sh"
. "$SRC/installer/flow.sh"

interactive() { [ -t 0 ] && [ -t 1 ]; }

installed_here() { [ -e "$CFG/quickshell/kurenai/shell.qml" ] || [ -x "$BIN/kurenai-ctl" ]; }

# Never replace the lock screen's files while the screen is locked (checked before any package is touched).
lock_guard() {
  [ "${KURENAI_FORCE:-0}" = 1 ] && return 0
  have qs || return 0
  if [ "$(qs -c kurenai-lock ipc call lock status 2>/dev/null || true)" = "locked" ]; then
    tui_end
    echo "The locker says the screen is locked, so I refuse to change the lock screen's files." >&2
    echo "If you are reading this on your normal desktop, that state is stale. Run  kurenai-ctl lock-reset  and try again," >&2
    echo "or:  KURENAI_FORCE=1 bash install.sh" >&2
    exit 1
  fi
}

ctl_path() { if [ -x "$BIN/kurenai-ctl" ]; then echo "$BIN/kurenai-ctl"; else echo "$SRC/bin/kurenai-ctl"; fi; }

# ---- small modes ----------------------------------------------------------------------------------------------------------
list_packages() {
  local id st mark
  printf '%-24s %-4s %-9s %-8s %-7s %s\n' PACKAGE TIER STATUS MINIMAL FULL "WHY"
  for id in "${PKG_IDS[@]}"; do
    st="-"; is_arch && st="$(pstat "${P_NAME[$id]}")"
    printf '%-24s %-4s %-9s %-8s %-7s %s\n' "${P_NAME[$id]}" "${P_TIER[$id]}" "$st" "$([ "${P_MIN[$id]}" = 1 ] && echo yes || echo no)" "$([ "${P_FULL[$id]}" = 1 ] && echo yes || echo no)" "${P_WHY[$id]}"
  done
  echo
  echo "TIER: R required, F recommended, O optional. STATUS: installed | repo (in your enabled repositories) | other (not there: AUR, or a name your repositories do not have)."
}

do_check() {
  CRUMB=""; tui_end
  step "-" "Health check (read-only)"
  if installed_here; then "$(ctl_path)" validate 2>&1 | sed 's/^/  /' || true
  else say "  KURENAI is not installed for this user."; fi
  local miss; miss="$(missing_report)"
  echo
  if [ -n "$miss" ]; then warn "packages KURENAI wants that are not installed: $miss"; say "     sudo pacman -S --needed $miss"
  else okm "no required or recommended package is missing"; fi
  [ "$(aur_helper)" = "" ] || say "  (AUR helper found: $(aur_helper))"
}

do_remove() {
  if ! installed_here; then CRUMB=""; tui_end; say "Nothing from KURENAI was found for this user. Nothing to remove."; return 0; fi
  if [ "$YES" != 1 ] && ! tui_confirm "Undo KURENAI now? (hooks removed, files moved aside, nothing deleted)" n; then CRUMB=""; tui_end; say "Left as it is."; return 0; fi
  CRUMB=""; tui_end
  step "-" "Removing KURENAI (kurenai-ctl rollback)"
  if [ "$DRY" = 1 ]; then say "  (--dry-run) would run: $(ctl_path) rollback"; return 0; fi
  "$(ctl_path)" rollback && okm "done. Packages are not removed (pacman -R if you want them gone). Backups are in $STATE/backups" || bad "rollback did not finish: see the message above"
}

# ---- the new-install path -------------------------------------------------------------------------------------------------
profile_name() { case "$PROFILE" in full) echo Full ;; minimal) echo Minimal ;; *) echo Custom ;; esac; }

# the review, then the confirmation. 0 = go ahead, 1 = back / declined, 2 = finished without changing anything (--dry-run),
# 3 = could not ask (no terminal and no --yes)
review_and_confirm() {
  local name="$1" text
  build_plan; text="$(review_text "$name")"
  if [ "$YES" = 1 ] || ! interactive; then
    CRUMB=""; tui_end
    printf '%s\n' "$text" | sed -e 's/^## /\n== /' -e 's/^!! /  ! /' -e 's/^-- /  /'
  else
    CRUMB="New install  $G_ARROW  Review"
    tui_pager "Review: nothing has been changed yet" "$text" "go on" || return 1
  fi
  if [ "$DRY" = 1 ]; then CRUMB=""; tui_end; echo; echo "(--dry-run) Nothing was changed."; return 2; fi
  if [ "$YES" != 1 ]; then
    if ! interactive; then echo; echo "Nothing was changed. Run again with --yes to apply this, or in a terminal to confirm it there."; return 3; fi
    tui_confirm "Apply all of this now?" n || return 1
  fi
  return 0
}

# 0 = installed (or dry-run shown), 1 = went back to the first menu, 2 = stopped
new_install() {
  local name rc
  while :; do
    if [ -z "$PROFILE" ]; then
      interactive || die "no terminal and no profile: add --full or --minimal"
      screen_profile || return 1
    fi
    name="$(profile_name)"
    if [ "$PROFILE" = custom ]; then
      interactive || die "--custom needs a terminal (use --full or --minimal in scripts)"
      screen_custom_base || { PROFILE=""; continue; }
      init_selection "$BASE"
      while :; do
        screen_custom_hub || { PROFILE=""; continue 2; }
        review_and_confirm "$name"; rc=$?
        [ "$rc" = 1 ] && continue
        break
      done
    else
      init_selection "$PROFILE"
      review_and_confirm "$name"; rc=$?
      [ "$rc" = 1 ] && { PROFILE=""; continue; }
    fi
    case "$rc" in
      0) lock_guard; do_install "$name" || return 2; return 0 ;;
      2) return 0 ;;
      *) return 2 ;;
    esac
  done
}

# ---- main -----------------------------------------------------------------------------------------------------------------
main() {
  detect_hardware; load_catalog
  if [ "$LIST_ONLY" = 1 ]; then list_packages; exit 0; fi
  local found=0; installed_here && found=1

  # no flag and no terminal: nothing sensible to ask
  if [ -z "$MODE_FLAG" ] && ! interactive; then usage; echo; die "no terminal: pick a mode, for example  --upgrade  or  --full --dry-run"; fi

  tui_init
  local mode="$MODE_FLAG"
  while :; do
    if [ -z "$mode" ]; then
      screen_mode "$found" || { tui_end; echo "Nothing was changed."; exit 0; }
      case "$MODE_PICK" in 0) mode=upgrade ;; 1) mode=new ;; 2) mode=check ;; 3) mode=remove ;; *) tui_end; echo "Nothing was changed."; exit 0 ;; esac
    fi
    case "$mode" in
      upgrade)
        if [ "$found" != 1 ]; then
          if [ -n "$PROFILE" ] || ! interactive; then CRUMB=""; tui_end; echo "No KURENAI install was found for this user: carrying on as a new install."
          else tui_note "No KURENAI install was found for this account, so there is nothing to upgrade. Carrying on with a new install." "Nothing to upgrade"; fi
          mode=new; continue
        fi
        if [ "$DRY" = 1 ]; then
          CRUMB=""; tui_end
          echo "(--dry-run) An upgrade would: back up ~/.config/hypr and ~/.config/quickshell; replace KURENAI's files (old ones moved aside, your edited"
          echo "keybinds / autostart / lock files kept, new versions saved as .new); check your saved state files and reset any that are not valid JSON;"
          echo "run kurenai-ctl validate; restart the shell only if it is running. It installs no packages and asks nothing. Nothing was changed."
          exit 0
        fi
        lock_guard
        do_upgrade || exit 1
        exit 0 ;;
      new)
        new_install; rc=$?
        if [ "$rc" = 1 ]; then
          if [ -z "$MODE_FLAG" ]; then mode=""; continue; fi
          tui_end; echo "Nothing was changed."; exit 0
        fi
        [ "$rc" = 0 ] && [ "$DRY" != 1 ] && final_notes
        exit "$([ "$rc" = 2 ] && echo 1 || echo 0)" ;;
      check)  do_check; exit 0 ;;
      remove) do_remove; exit 0 ;;
    esac
  done
}

main
