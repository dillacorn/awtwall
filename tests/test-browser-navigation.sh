#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/awtwall"

# Exercise the real navigation and menu functions without starting a compositor.
for fn in clamp_int update_focus_state move_sel_delta move_sel_grid option_menu; do
  definition="$(awk -v fn="$fn" '$0 == fn "() {" { found=1 } found { print } found && /^}/ { exit }' "$APP")"
  [[ -n "$definition" ]] || { printf 'Missing function: %s\n' "$fn" >&2; exit 1; }
  eval "$definition"
done

fail() { printf 'FAIL: %s\n' "$*" >&2; return 1; }
expect() {
  [[ "$SEL" == "$1" ]] || fail "expected selection $1, got $SEL"
  [[ "$LAST_SEL" == "$SEL" && "$LAST_FOCUS" == "${FILES[$SEL]}" ]] || fail "focus state not updated"
}

FILES=(a b c d e f g h)
GRID_COLS=3
SEL=0
move_sel_grid 0 -1; expect 7
move_sel_grid 0 1; expect 0
move_sel_delta -1 1; expect 7
move_sel_delta 1 1; expect 0
SEL=1
move_sel_grid 0 -1; expect 0
move_sel_grid 0 1; expect 3
SEL=6
move_sel_grid 0 1; expect 7
move_sel_grid 0 1; expect 0
move_sel_delta -6; expect 0
SEL=7
move_sel_delta 6; expect 7
FILES=(only)
SEL=0
move_sel_grid 0 -1; expect 0
move_sel_grid 0 1; expect 0
FILES=()
move_sel_grid 0 -1
move_sel_delta 1 1
[[ "$SEL" == 0 ]] || fail "empty grid moved"

PREVIEW_MODE=disabled
NEED_FULL_REDRAW=0
term_cols() { printf '80'; }
term_lines() { printf '24'; }
draw_option_menu() { OPTION_MENU_TOP=0; OPTION_MENU_VISIBLE_ROWS=2; }
read_key() { local k; IFS= read -r k || return 1; printf '%s' "$k"; }
values=(one two three)
labels=(One Two Three)
option_menu Title one values labels 0 b <<< $'k\n '
[[ "$OPTION_MENU_VALUE" == three ]] || fail "menu up did not wrap"
option_menu Title three values labels 0 b <<< $'j\n '
[[ "$OPTION_MENU_VALUE" == one ]] || fail "menu down did not wrap"
if option_menu Title one values labels 0 b <<< 'b'; then fail "same key did not close menu"; fi
for back in b B q Q $'\e'; do
  NEED_FULL_REDRAW=0
  if option_menu Title two values labels 0 e <<< "$back"; then fail "Back accepted a selection"; fi
  [[ -z "$OPTION_MENU_VALUE" && "$NEED_FULL_REDRAW" == 1 ]] || fail "Back did not restore browser"
done
if option_menu Title two values labels 0 e <<< 'e'; then fail "setting shortcut did not close menu"; fi

printf 'PASS: browser and option menu navigation\n'
