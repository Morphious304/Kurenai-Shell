#!/usr/bin/env bash
# KURENAI installer: terminal UI primitives (sourced by install.sh; not run alone).
#
#   tui_init / tui_end            enter / leave the full-screen view (alternate screen, hidden cursor); always restored on exit
#   tui_menu     TITLE HINT       pick one:   MENU_LABEL[] MENU_DESC[]  ->  REPLY = index, status 1 = back/quit
#   tui_checks   TITLE HINT       pick many:  CK_ID[] CK_LABEL[] CK_DESC[] CK_STATE[] CK_LOCK[] CK_GROUP[]  ->  CK_STATE updated, status 1 = back
#   tui_pager    TITLE TEXT       read a long text, scrollable:  status 0 = continue, 1 = back
#   tui_confirm  QUESTION [y|n]   yes / no (default shown in capitals)
#   tui_ask      PROMPT           one line of text  ->  REPLY
#   tui_note     TEXT             a message, wait for Enter
# With no usable terminal (not a tty, TERM=dumb, too small) every one of these falls back to plain numbered prompts.
# NO_COLOR is honoured; a non-UTF-8 locale gets ASCII drawing characters.

TUI_ON=0          # full-screen mode active
TUI_PLAIN=0       # 1: numbered prompts instead of the full-screen view

# ---- look ---------------------------------------------------------------------------------------------------------------
# The colours are the shell's own tokens (quickshell/kurenai/Theme.qml, the built-in palette), so the installer looks like what it installs:
#   bg #242424 charcoal   raised #3A3535 (the selected row)   text #F4E8BE bone   muted #A8A393
#   accent #F04436 vermilion (marks and lines only)   accentText #FF6B5C (small coloured text)   teal #70A6A0 (ok)   amber #F0A333 (warning)
#   inkOnAccent #1A1A1A (text on a vermilion fill: the seal)
# Contrast on the charcoal: bone 12.7, muted 6.2, accentText 5.6, teal 5.7, amber 7.4 (all WCAG AA or better); vermilion itself is 4.1
# so it is only used for marks, lines and the seal, never for small text. Without truecolor the nearest 256-colour values are used.
tui_theme() {
  local utf=0
  case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in *[Uu][Tt][Ff]-8*|*[Uu][Tt][Ff]8*) utf=1 ;; esac
  C_BG=; C_SEL=; C_SEAL=
  if [ -n "${NO_COLOR:-}" ] || [ "${TERM:-dumb}" = dumb ] || [ ! -t 1 ]; then
    C_ACC=; C_ACCT=; C_BONE=; C_TEXT2=; C_DIM=; C_LINE=; C_OK=; C_WARN=; C_BAD=; C_B=; C_R0=; C_R=; C_REV=
  else
    local esc=$'\e'
    C_R0="${esc}[0m"; C_B="${esc}[1m"; C_REV="${esc}[7m"
    if [ "${COLORTERM:-}" = truecolor ] || [ "${COLORTERM:-}" = 24bit ]; then
      C_ACC="${esc}[38;2;240;68;54m";  C_ACCT="${esc}[38;2;255;107;92m"
      C_BONE="${esc}[38;2;244;232;190m"; C_TEXT2="${esc}[38;2;216;207;179m"; C_DIM="${esc}[38;2;168;163;147m"
      C_LINE="${esc}[38;2;94;90;79m"
      C_OK="${esc}[38;2;112;166;160m"; C_WARN="${esc}[38;2;240;163;51m"; C_BAD="${esc}[38;2;255;107;92m"
      C_BG="${esc}[48;2;36;36;36m"; C_SEL="${esc}[48;2;58;53;53m"
      C_SEAL="${esc}[48;2;240;68;54m${esc}[38;2;26;26;26m"
    else
      C_ACC="${esc}[38;5;203m"; C_ACCT="${esc}[38;5;209m"
      C_BONE="${esc}[38;5;223m"; C_TEXT2="${esc}[38;5;187m"; C_DIM="${esc}[38;5;144m"; C_LINE="${esc}[38;5;240m"
      C_OK="${esc}[38;5;109m"; C_WARN="${esc}[38;5;179m"; C_BAD="${esc}[38;5;209m"
      C_BG="${esc}[48;5;235m"; C_SEL="${esc}[48;5;237m"
      C_SEAL="${esc}[48;5;203m${esc}[38;5;234m"
    fi
    C_R="$C_R0"          # tui_paint adds the charcoal background to C_R while the full-screen view is up
  fi
  if [ "$utf" = 1 ]; then
    G_ON="◉"; G_OFF="○"; G_LOCK="◈"; G_PTR="▸"; G_BAR="━"; G_DOT="·"; G_UP="▲"; G_DN="▼"; G_ARROW="›"; G_OKM="✓"; G_NO="✗"; G_SEAL=" 紅 "
  else
    G_ON="[x]"; G_OFF="[ ]"; G_LOCK="[#]"; G_PTR=">"; G_BAR="-"; G_DOT="."; G_UP="^"; G_DN="v"; G_ARROW=">"; G_OKM="ok"; G_NO="x"; G_SEAL=" K "
  fi
}

# the charcoal background for the full-screen view only; the normal terminal (pacman output, the step log) keeps its own background
tui_paint() {   # on | off
  if [ "$1" = on ] && [ -n "$C_BG" ]; then C_R="$C_R0$C_BG$C_BONE"; printf '%s%s\e[2J' "$C_BG" "$C_BONE"; else C_R="$C_R0"; fi
}

# ---- screen -------------------------------------------------------------------------------------------------------------
tui_size() {
  ROWS="$(tput lines 2>/dev/null || echo 24)"; COLS="$(tput cols 2>/dev/null || echo 80)"
  case "$ROWS" in ''|*[!0-9]*) ROWS=24 ;; esac
  case "$COLS" in ''|*[!0-9]*) COLS=80 ;; esac
  W=$(( COLS > 100 ? 100 : COLS ))
}

tui_init() {
  tui_theme
  if [ "$TUI_PLAIN" = 1 ] || [ ! -t 0 ] || [ ! -t 1 ] || [ "${TERM:-dumb}" = dumb ]; then TUI_PLAIN=1; return 0; fi
  tui_size
  if [ "$ROWS" -lt 18 ] || [ "$COLS" -lt 60 ]; then TUI_PLAIN=1; return 0; fi
  TUI_ON=1
  printf '\e[?1049h\e[?25l'          # alternate screen, hide cursor
  tui_paint on
  trap 'tui_end' EXIT
  trap 'tui_end; exit 130' INT TERM HUP
  trap 'tui_size; TUI_DIRTY=1' WINCH
}

tui_end() {
  [ "$TUI_ON" = 1 ] || return 0
  TUI_ON=0
  printf '\e[0m\e[?25h\e[?1049l'     # show cursor, leave the alternate screen
  tui_paint off
  stty sane 2>/dev/null || true
}

# leave the full-screen view for something noisy (sudo / pacman need the normal terminal); tui_resume comes back
tui_suspend() { if [ "$TUI_ON" = 1 ]; then printf '\e[0m\e[?25h\e[?1049l'; tui_paint off; TUI_SUSPENDED=1; fi; }
tui_resume()  { if [ "${TUI_SUSPENDED:-0}" = 1 ]; then printf '\e[?1049h\e[?25l'; tui_paint on; TUI_SUSPENDED=0; fi; }

# ---- keys ---------------------------------------------------------------------------------------------------------------
# sets KEY to: up down left right pgup pgdn home end enter space esc tab or the character itself
tui_key() {
  local k rest
  KEY=
  IFS= read -rsn1 k || { KEY=eof; return 0; }
  if [ "$k" = $'\e' ]; then
    if IFS= read -rsn2 -t 0.03 rest; then
      case "$rest" in
        '[A'|'OA') KEY=up ;;   '[B'|'OB') KEY=down ;;
        '[C'|'OC') KEY=right ;; '[D'|'OD') KEY=left ;;
        '[H'|'OH') KEY=home ;;  '[F'|'OF') KEY=end ;;
        '[5') IFS= read -rsn1 -t 0.03 rest; KEY=pgup ;;
        '[6') IFS= read -rsn1 -t 0.03 rest; KEY=pgdn ;;
        '[1'|'[7') IFS= read -rsn1 -t 0.03 rest; KEY=home ;;
        '[4'|'[8') IFS= read -rsn1 -t 0.03 rest; KEY=end ;;
        *) KEY=esc ;;
      esac
    else
      KEY=esc
    fi
    return 0
  fi
  case "$k" in
    '') KEY=enter ;;
    ' ') KEY=space ;;
    $'\t') KEY=tab ;;
    $'\x7f'|$'\b') KEY=backspace ;;
    *) KEY="$k" ;;
  esac
}

# ---- drawing helpers ------------------------------------------------------------------------------------------------------
rule() { local n="${1:-$W}" i out=""; for ((i = 0; i < n; i++)); do out+="$G_BAR"; done; printf '%s' "$out"; }
# the header rule: a short vermilion stroke, then the shell's faint border colour
hrule() { local n="${1:-$W}"; printf '%s%s%s%s%s' "$C_ACC" "$(rule 8)" "$C_LINE" "$(rule $((n - 8)))" "$C_R"; }

# text cut to N columns (plain text only, no escape codes inside)
clip() { local s="$1" n="$2"; if [ "${#s}" -gt "$n" ]; then printf '%s' "${s:0:$((n - 1))}…"; else printf '%s' "$s"; fi; }

# wrap TEXT to WIDTH columns into the array WRAPPED
wrap() {
  local text="$1" width="$2" line="" word
  WRAPPED=()
  for word in $text; do
    if [ -z "$line" ]; then line="$word"
    elif [ $(( ${#line} + 1 + ${#word} )) -le "$width" ]; then line+=" $word"
    else WRAPPED+=("$line"); line="$word"; fi
  done
  [ -n "$line" ] && WRAPPED+=("$line")
  return 0
}

# the header: logo line, breadcrumb, rule
tui_header() {
  local crumb="${CRUMB:-}"
  printf '\e[H'
  printf ' %s%s%s%s %s%sKURENAI%s %sinstaller%s' "$C_SEAL" "$C_B" "$G_SEAL" "$C_R" "$C_B" "$C_BONE" "$C_R" "$C_DIM" "$C_R"
  [ -n "$crumb" ] && printf '   %s%s%s' "$C_DIM" "$crumb" "$C_R"
  printf '\e[K\n%s\e[K\n' "$(hrule "$W")"
}

tui_footer() {   # the key help sits on the last row
  printf '\e[%d;1H%s%s%s\e[K' "$ROWS" "$C_DIM" "$(clip "$1" "$((W - 1))")" "$C_R"
}

# ---- one choice ---------------------------------------------------------------------------------------------------------
# MENU_LABEL[] MENU_DESC[]; MENU_START (index to begin on)
tui_menu() {
  local title="$1" hint="${2:-}" n="${#MENU_LABEL[@]}" i sel="${MENU_START:-0}"
  MENU_START=0
  if [ "$TUI_PLAIN" = 1 ]; then
    echo; echo "== $title"; [ -n "$hint" ] && echo "$hint"
    for ((i = 0; i < n; i++)); do printf '  %d) %s\n       %s\n' "$((i + 1))" "${MENU_LABEL[i]}" "${MENU_DESC[i]}"; done
    while :; do
      printf 'Choose 1-%d (q = back): ' "$n"; local a; IFS= read -r a || return 1
      case "$a" in q|Q) return 1 ;; esac
      if [[ "$a" =~ ^[0-9]+$ ]] && [ "$a" -ge 1 ] && [ "$a" -le "$n" ]; then REPLY=$((a - 1)); return 0; fi
    done
  fi
  TUI_DIRTY=1
  while :; do
    tui_header
    printf '\e[K\n  %s%s%s%s\e[K\n' "$C_B" "$C_BONE" "$title" "$C_R"
    [ -n "$hint" ] && { wrap "$hint" "$((W - 4))"; local l; for l in "${WRAPPED[@]}"; do printf '  %s%s%s\e[K\n' "$C_DIM" "$l" "$C_R"; done; }
    printf '\e[K\n'
    for ((i = 0; i < n; i++)); do
      if [ "$i" = "$sel" ]; then
        printf '%s  %s%s %s%s%s\e[K%s\n' "$C_SEL" "$C_ACC" "$G_PTR" "$C_B" "$C_BONE" "${MENU_LABEL[i]}" "$C_R"
        wrap "${MENU_DESC[i]}" "$((W - 8))"; local l; for l in "${WRAPPED[@]}"; do printf '%s      %s%s\e[K%s\n' "$C_SEL" "$C_TEXT2" "$l" "$C_R"; done
      else
        printf '    %s%s%s\e[K\n' "$C_TEXT2" "${MENU_LABEL[i]}" "$C_R"
      fi
    done
    printf '\e[J'
    tui_footer "up/down move   Enter choose   1-$n jump   q back"
    tui_key
    case "$KEY" in
      up|k) sel=$(( (sel + n - 1) % n )) ;;
      down|j|tab) sel=$(( (sel + 1) % n )) ;;
      home) sel=0 ;; end) sel=$((n - 1)) ;;
      enter|space|right|l) REPLY="$sel"; return 0 ;;
      q|Q|esc|left|h|eof) return 1 ;;
      [1-9]) if [ "$KEY" -le "$n" ]; then REPLY=$((KEY - 1)); return 0; fi ;;
    esac
  done
}

# ---- many choices ---------------------------------------------------------------------------------------------------------
# CK_ID[] CK_LABEL[] CK_DESC[] CK_STATE[] (0/1) CK_LOCK[] (1 = cannot be switched) CK_GROUP[] (a heading, shown when it changes)
# CK_NOTE[] (optional, a short right-hand status such as "installed")
tui_checks() {
  local title="$1" hint="${2:-}" n="${#CK_ID[@]}" i sel=0 top=0 view
  # start on the first item that can be changed
  for ((i = 0; i < n; i++)); do [ "${CK_LOCK[i]:-0}" = 1 ] || { sel=$i; break; }; done
  if [ "$TUI_PLAIN" = 1 ]; then
    while :; do
      echo; echo "== $title"; [ -n "$hint" ] && echo "$hint"
      local g=""
      for ((i = 0; i < n; i++)); do
        [ "${CK_GROUP[i]:-}" != "$g" ] && { g="${CK_GROUP[i]:-}"; echo "  -- $g"; }
        printf '  %3d) [%s]%s %s  %s\n' "$((i + 1))" "$([ "${CK_STATE[i]}" = 1 ] && echo x || echo ' ')" "$([ "${CK_LOCK[i]:-0}" = 1 ] && echo '#' || echo ' ')" "${CK_LABEL[i]}" "${CK_NOTE[i]:+(${CK_NOTE[i]})}"
      done
      printf 'Numbers to toggle (e.g. "3 5 8"), a = all, n = none, Enter = done, q = back: '
      local a; IFS= read -r a || return 1
      case "$a" in
        '') return 0 ;; q|Q) return 1 ;;
        a|A) for ((i = 0; i < n; i++)); do [ "${CK_LOCK[i]:-0}" = 1 ] || CK_STATE[i]=1; done ;;
        n|N) for ((i = 0; i < n; i++)); do [ "${CK_LOCK[i]:-0}" = 1 ] || CK_STATE[i]=0; done ;;
        *) local t; for t in $a; do
             if [[ "$t" =~ ^[0-9]+$ ]] && [ "$t" -ge 1 ] && [ "$t" -le "$n" ] && [ "${CK_LOCK[$((t - 1))]:-0}" != 1 ]; then
               CK_STATE[$((t - 1))]=$(( 1 - CK_STATE[t - 1] ))
             fi
           done ;;
      esac
    done
  fi
  TUI_DIRTY=1
  while :; do
    tui_size
    # rows: header 2 + title 1 + hint lines + blank + list + detail 3 + footer 1
    local hint_rows=0; if [ -n "$hint" ]; then wrap "$hint" "$((W - 4))"; hint_rows="${#WRAPPED[@]}"; fi
    view=$(( ROWS - 2 - 1 - hint_rows - 1 - 4 - 1 ))
    [ "$view" -lt 4 ] && view=4
    # one extra row for every group heading inside the window: keep it simple by scrolling on item index, headings are drawn when they change
    if [ "$sel" -lt "$top" ]; then top="$sel"; fi
    if [ "$sel" -ge $((top + view)) ]; then top=$(( sel - view + 1 )); fi
    tui_header
    printf '\e[K\n  %s%s%s%s\e[K\n' "$C_B" "$C_BONE" "$title" "$C_R"
    if [ -n "$hint" ]; then local l; for l in "${WRAPPED[@]}"; do printf '  %s%s%s\e[K\n' "$C_DIM" "$l" "$C_R"; done; fi
    local shown=0 g="" end=$(( top + view )); [ "$end" -gt "$n" ] && end=$n
    [ "$top" -gt 0 ] && printf '  %s%s more above%s\e[K\n' "$C_DIM" "$G_UP" "$C_R" || printf '\e[K\n'
    for ((i = top; i < end; i++)); do
      local box mark lab note rowbg="" bcol lcol
      if [ "${CK_STATE[i]}" = 1 ]; then box="$G_ON"; bcol="$C_ACC"; lcol="$C_BONE"; else box="$G_OFF"; bcol="$C_DIM"; lcol="$C_TEXT2"; fi
      [ "${CK_LOCK[i]:-0}" = 1 ] && { box="$G_LOCK"; bcol="$C_DIM"; lcol="$C_DIM"; }
      lab="$(clip "${CK_LABEL[i]}" $((W - 30)))"; note="${CK_NOTE[i]:-}"
      mark=" "
      if [ "$i" = "$sel" ]; then rowbg="$C_SEL"; mark="${C_ACC}${G_PTR}"; lcol="$C_B$C_BONE"; fi
      if [ "${CK_GROUP[i]:-}" != "$g" ]; then g="${CK_GROUP[i]:-}"; printf '  %s%s%s%s\e[K\n' "$C_ACCT" "$C_B" "$g" "$C_R"; fi
      printf '%s %s %s%s %s%s%s' "$rowbg" "$mark" "$bcol" "$box" "$lcol" "$lab" "$C_R$rowbg"
      [ -n "$note" ] && printf '  %s%s' "$C_DIM" "$note"
      printf '\e[K%s\n' "$C_R"
    done
    [ "$end" -lt "$n" ] && printf '  %s%s more below%s\e[K\n' "$C_DIM" "$G_DN" "$C_R"
    printf '\e[J'
    # the detail of the focused item, on the three rows above the footer
    wrap "${CK_DESC[sel]:-}" "$((W - 6))"
    local r
    printf '\e[%d;1H%s%s%s\e[K' "$((ROWS - 4))" "$C_LINE" "$(rule "$W")" "$C_R"
    for r in 0 1; do printf '\e[%d;1H    %s%s%s\e[K' "$((ROWS - 3 + r))" "$C_TEXT2" "${WRAPPED[r]:-}" "$C_R"; done
    tui_footer "up/down move   Space toggle   a all   n none   Enter done   q back"
    tui_key
    case "$KEY" in
      up|k)   [ "$sel" -gt 0 ] && sel=$((sel - 1)) ;;
      down|j) [ "$sel" -lt $((n - 1)) ] && sel=$((sel + 1)) ;;
      pgup)   sel=$(( sel - view < 0 ? 0 : sel - view )) ;;
      pgdn)   sel=$(( sel + view > n - 1 ? n - 1 : sel + view )) ;;
      home)   sel=0 ;; end) sel=$((n - 1)) ;;
      space|right|l|x)
        if [ "${CK_LOCK[sel]:-0}" != 1 ]; then CK_STATE[sel]=$(( 1 - CK_STATE[sel] )); fi ;;
      a) for ((i = 0; i < n; i++)); do [ "${CK_LOCK[i]:-0}" = 1 ] || CK_STATE[i]=1; done ;;
      n) for ((i = 0; i < n; i++)); do [ "${CK_LOCK[i]:-0}" = 1 ] || CK_STATE[i]=0; done ;;
      enter)  return 0 ;;
      q|Q|esc|left|h|eof) return 1 ;;
    esac
  done
}

# ---- reading ------------------------------------------------------------------------------------------------------------
# TEXT is lines separated by newlines. Lines starting with "## " are headings, "!! " a warning, "-- " dim.
tui_pager() {
  local title="$1" text="$2" ok_label="${3:-continue}"
  local -a lines=(); local ln
  tui_size
  # long lines are wrapped (keeping their kind and indent) rather than cut off
  local pre body ind w
  while IFS= read -r ln; do
    pre=""; body="$ln"
    case "$ln" in '## '*|'!! '*|'-- '*) pre="${ln:0:3}"; body="${ln:3}" ;; esac
    w=$(( W - 5 )); [ "$w" -lt 20 ] && w=20
    if [ "$TUI_PLAIN" = 1 ] || [ "${#body}" -le "$w" ]; then lines+=("$pre$body"); continue; fi
    ind="${body%%[![:space:]]*}"
    # cut at the last space that fits, keep the spacing inside the line (aligned columns stay aligned); a continuation line is
    # indented under the text column of a "+ name   why" line, otherwise two spaces deeper than the line itself
    local cind=$(( ${#ind} + 2 ))
    [[ "$body" =~ ^([[:space:]]+\+[[:space:]]+[^[:space:]]+[[:space:]]+) ]] && cind="${#BASH_REMATCH[1]}"
    local rest="$body" cut head pad first=1
    printf -v pad '%*s' "$cind" ''
    while [ "${#rest}" -gt "$w" ]; do
      cut="${rest:0:$w}"; head="${cut% *}"; [ "$head" = "$cut" ] && head="$cut"
      [ -n "${head//[[:space:]]/}" ] || head="$cut"
      if [ "$first" = 1 ]; then lines+=("$pre$head"); first=0; else lines+=("$pre$pad$head"); fi
      rest="${rest:${#head}}"; rest="${rest#"${rest%%[![:space:]]*}"}"
      w=$(( W - 5 - cind )); [ "$w" -lt 20 ] && w=20
    done
    if [ "$first" = 1 ]; then lines+=("$pre$rest"); else lines+=("$pre$pad$rest"); fi
  done <<<"$text"
  local n="${#lines[@]}" top=0 view i
  if [ "$TUI_PLAIN" = 1 ]; then
    echo; echo "== $title"; printf '%s\n' "$text" | sed -e 's/^## /\n== /' -e 's/^!! /  ! /' -e 's/^-- /  /'; return 0
  fi
  TUI_DIRTY=1
  while :; do
    tui_size
    view=$(( ROWS - 5 )); [ "$view" -lt 5 ] && view=5
    local maxtop=$(( n - view )); [ "$maxtop" -lt 0 ] && maxtop=0
    [ "$top" -gt "$maxtop" ] && top="$maxtop"; [ "$top" -lt 0 ] && top=0
    tui_header
    printf '\e[K\n  %s%s%s%s\e[K\n' "$C_B" "$C_BONE" "$title" "$C_R"
    for ((i = top; i < top + view && i < n; i++)); do
      ln="${lines[i]}"
      case "$ln" in
        '## '*) printf '  %s%s%s%s\e[K\n' "$C_ACCT" "$C_B" "$(clip "${ln:3}" $((W - 3)))" "$C_R" ;;
        '!! '*) printf '  %s%s%s\e[K\n' "$C_WARN" "$(clip "${ln:3}" $((W - 3)))" "$C_R" ;;
        '-- '*) printf '  %s%s%s\e[K\n' "$C_DIM" "$(clip "${ln:3}" $((W - 3)))" "$C_R" ;;
        *)      printf '  %s%s%s\e[K\n' "$C_BONE" "$(clip "$ln" $((W - 3)))" "$C_R" ;;
      esac
    done
    printf '\e[J'
    local pos=""; [ "$n" -gt "$view" ] && pos="   ($((top + 1))-$(( top + view > n ? n : top + view )) of $n)"
    tui_footer "up/down scroll   PgUp/PgDn   Enter ${ok_label}   q back${pos}"
    tui_key
    case "$KEY" in
      up|k) top=$((top - 1)) ;; down|j) top=$((top + 1)) ;;
      pgup) top=$((top - view)) ;; pgdn|space) top=$((top + view)) ;;
      home) top=0 ;; end) top="$maxtop" ;;
      enter) return 0 ;;
      q|Q|esc|left|h|eof) return 1 ;;
    esac
  done
}

# ---- yes / no, one line, a note -------------------------------------------------------------------------------------------
tui_confirm() {
  local q="$1" def="${2:-n}" a
  if [ "$TUI_ON" = 1 ] && [ "${TUI_SUSPENDED:-0}" != 1 ]; then
    tui_footer "" >/dev/null
    printf '\e[%d;1H%s%s%s %s[%s]%s ' "$((ROWS - 1))" "$C_B$C_BONE" "$(clip "$q" $((W - 12)))" "$C_R" "$C_DIM" "$([ "$def" = y ] && echo Y/n || echo y/N)" "$C_R"
    printf '\e[K'
    while :; do
      tui_key
      case "$KEY" in
        y|Y) printf '\e[%d;1H\e[K' "$((ROWS - 1))"; return 0 ;;
        n|N|q|esc) printf '\e[%d;1H\e[K' "$((ROWS - 1))"; return 1 ;;
        enter) printf '\e[%d;1H\e[K' "$((ROWS - 1))"; [ "$def" = y ]; return ;;
      esac
    done
  fi
  while :; do
    printf '%s [%s] ' "$q" "$([ "$def" = y ] && echo Y/n || echo y/N)"
    IFS= read -r a || return 1
    case "${a:-$def}" in y|Y|yes) return 0 ;; n|N|no) return 1 ;; esac
  done
}

tui_ask() {
  local p="$1" a
  if [ "$TUI_ON" = 1 ] && [ "${TUI_SUSPENDED:-0}" != 1 ]; then
    printf '\e[%d;1H\e[K  %s%s%s ' "$((ROWS - 1))" "$C_B$C_BONE" "$p" "$C_R"
    printf '\e[?25h'; IFS= read -re a || a=""; printf '\e[?25l'
    printf '\e[%d;1H\e[K' "$((ROWS - 1))"
  else
    printf '%s ' "$p"; IFS= read -r a || a=""
  fi
  REPLY="$a"
}

tui_note() {
  local text="$1"
  if [ "$TUI_PLAIN" = 1 ]; then echo; echo "$text"; printf 'Press Enter. '; IFS= read -r _ || true; return 0; fi
  tui_pager "${2:-Note}" "$text" "continue" || true
}
