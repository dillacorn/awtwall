#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C.UTF-8
WALLPICKER_ICONS=unicode
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/awtwall"
for fn in ui_action_icon ui_action_hint ui_action_row ui_action_at draw_help draw_status_bars handle_mouse_event draw_option_menu option_menu purge_preview_cache; do
  definition="$(awk -v fn="$fn" '$0 == fn "() {" { found=1 } found { print } found && /^}/ { exit }' "$APP")"
  [[ -n "$definition" ]] || { printf 'Missing function: %s\n' "$fn" >&2; exit 1; }
  eval "$definition"
done
fail() { printf 'FAIL: %s\n' "$*" >&2; return 1; }
declare -A UI_HIT_REGIONS=()
ui_goto() { :; }
ui_clear() { UI_HIT_REGIONS=(); }
ui_bold() { :; }
ui_rev() { :; }
ui_clear_line() { :; }
ui_dim() { :; }
ui_color_reset() { :; }
term_cols() { printf '%s' "$COLS"; }
term_lines() { printf '24'; }
expect_hit() {
  local actual
  actual="$(ui_action_at "$1" "$2")" || fail "missing hit at $1:$2"
  [[ "$actual" == "$3" ]] || fail "expected $3, got $actual"
}
expect_miss() {
  if ui_action_at "$1" "$2" >/dev/null; then fail "unexpected hit at $1:$2"; fi
}
find_hit() {
  local row="$1" key="$2" region a left right
  for region in "${!UI_HIT_REGIONS[@]}"; do
    if [[ "$region" == "$row:"* && "${UI_HIT_REGIONS[$region]}" == "$key" ]]; then
      IFS=: read -r a left right <<< "$region"
      expect_hit "$row" "$left" "$key"
      expect_hit "$row" "$right" "$key"
      printf '%s' "$left"
      return 0
    fi
  done
  fail "missing action $key on row $row"
}

# Both icon sets preserve single-cell geometry and the whole clickable label.
for style in unicode nerd; do
  WALLPICKER_ICONS="$style"
  ui_action_icon glyph_out m
  if [[ "$style" == nerd ]]; then
    [[ "$glyph_out" == $'\uf108 ' ]] || fail 'Nerd Font monitor missing'
    ui_action_icon glyph_out D
    [[ "$glyph_out" == $'\uf07b ' ]] || fail 'Nerd Font folder missing'
    ui_action_icon glyph_out x
    [[ "$glyph_out" == $'\uf1f8 ' ]] || fail 'Nerd Font trash missing'
  else
    [[ "$glyph_out" == '▣ ' ]] || fail 'Unicode monitor missing'
  fi
  ui_action_row 7 40 fit m Display b Backend >/dev/null
  expect_hit 7 2 m; expect_hit 7 12 m
  expect_miss 7 13; expect_miss 7 14
  expect_hit 7 15 b; expect_hit 7 25 b
done
WALLPICKER_ICONS=nerd
LC_ALL=C ui_action_icon glyph_out m
[[ -z "$glyph_out" ]] || fail 'non-UTF-8 icon fallback failed'
WALLPICKER_ICONS=unicode

# Bold shortcut, dim description, no underline.
rendered="$(ui_action_row 7 40 fit a 'AAA' f 'Find')"
[[ "$rendered" == *$'\e[2mAAA\e[0m\e[1m a\e[0m'* ]] || fail 'shortcut styling or position missing'
[[ "$rendered" == *'Find'$'\e[0m\e[1m f\e[0m'* ]] || fail 'Find shortcut styling or position missing'
[[ "$rendered" != *$'\e[4m'* ]] || fail 'underlined control label'
[[ "$rendered" == *$'\e[36m⌕\e[39m\e[2m Find\e[0m'* ]] || fail 'icon accent or dim label missing'
WALLPICKER_ICONS=nerd
rendered="$(ui_action_row 7 40 fit m Display)"
[[ "$rendered" == *$'\e[36m\uf108\e[39m\e[2m Display\e[0m\e[1m m\e[0m'* ]] || fail 'Nerd Font icon accent missing'
WALLPICKER_ICONS=unicode

# Width and hit regions include the shortcut and icon, but not ANSI bytes.
ui_action_row 7 32 fit a 'AAA' s 'BBB' '' 'info' u 'CCC' >/dev/null
expect_hit 7 2 a; expect_hit 7 6 a
expect_miss 7 7; expect_miss 7 8
expect_hit 7 9 s; expect_hit 7 13 s
expect_miss 7 16
expect_hit 7 22 u; expect_hit 7 26 u
ui_action_row 7 6 fit a 'AAA' s 'BBB' >/dev/null
expect_hit 7 2 a; expect_miss 7 9
rendered="$(ui_action_row 7 5 clip f 'Find: long')"
[[ "$rendered" == *$'\e[1m f\e[0m'* ]] || fail 'clipping lost shortcut'
ui_action_row 7 5 clip f 'Find: long' >/dev/null
expect_hit 7 5 f; expect_miss 7 6
ui_action_row 7 2 clip f 'Find' >/dev/null
expect_miss 7 2
ui_action_row 7 20 fit ' ' 'Select' >/dev/null
expect_hit 7 2 ' '
# Check Unicode cell width independent of bytes and all of a wide label.
ui_action_row 7 20 clip f '画像' a 'A' >/dev/null
expect_hit 7 2 f; expect_hit 7 9 f; expect_miss 7 10; expect_hit 7 12 a

COLS=160
SELECT_ONLY=0
APP_NAME=awtwall
FILES=(a b); ALL_FILES=(a b c)
SEL=0; PAGE_SIZE=2; RECURSIVE=1
DISPLAY_TARGET=DP-1; WALL_DIR=/wallpapers
FILTER_KIND=ALL; FILTER_QUERY=""
STATUS_MSG=Ready; LAST_ENCODER_ERR=""
SIXEL_ENCODER_LABEL=disabled
backend_label() { printf 'awww'; }
short_path() { printf '%s' "$1"; }
sanitize_text() { printf '%s' "$1"; }
rendered="$(draw_status_bars)"
[[ "$rendered" == *'Backend: awww'$'\e[0m\e[1m b\e[0m'* ]] || fail 'backend shortcut missing'
[[ "$rendered" == *'Display: DP-1'$'\e[0m\e[1m m\e[0m'* ]] || fail 'display shortcut missing'
draw_status_bars >/dev/null
find_hit 2 D >/dev/null
for action in e n f; do find_hit 3 "$action" >/dev/null; done
for action in b m; do find_hit 1 "$action" >/dev/null; done
draw_help >/dev/null
for action in q h k j l $'\e[5~' $'\e[6~' $'\e[H' $'\e[F' R c r; do find_hit 22 "$action" >/dev/null; done
for action in o x v z t d p i P E; do find_hit 23 "$action" >/dev/null; done
for region in "${!UI_HIT_REGIONS[@]}"; do
  [[ "${UI_HIT_REGIONS[$region]}" != '?' && "${UI_HIT_REGIONS[$region]}" != ' ' ]] || fail 'unnecessary More or Apply button'
done
SELECT_ONLY=1
draw_status_bars >/dev/null
draw_help >/dev/null
for region in "${!UI_HIT_REGIONS[@]}"; do
  [[ "$region" != 1:* ]] || fail 'selection-only header has backend controls'
  if [[ "${UI_HIT_REGIONS[$region]}" =~ ^(b|m|r|z|t|d|p|i|P|E)$ ]]; then
    fail 'normal-mode shortcut exposed in selection-only'
  fi
done
COLS=40
draw_status_bars >/dev/null
draw_help >/dev/null
find_hit 22 '?' >/dev/null
find_hit 22 q >/dev/null
COLS=80
SELECT_ONLY=0
draw_status_bars >/dev/null
draw_help >/dev/null
RESIZE_PENDING=0
NEED_FULL_REDRAW=0
TERM_LINES_LAST=24
TOP_LINES=4
BOTTOM_LINES=3
detect_term_resize() { :; }
mouse_tile_index_at() { fail 'header/footer click leaked to tile handler'; }
menu_x="$(find_hit 22 '?')"
quit_x="$(find_hit 22 q)"
find_x="$(find_hit 3 f)"
handle_mouse_event "$(printf '\e[<0;%s;22M' "$menu_x")"
[[ "$MOUSE_ACTION_KEY" == '?' ]] || fail 'click did not dispatch Menu'
handle_mouse_event "$(printf '\e[<0;%s;22M' "$quit_x")"
[[ "$MOUSE_ACTION_KEY" == q ]] || fail 'click did not dispatch Quit'
handle_mouse_event "$(printf '\e[<0;%s;3M' "$find_x")"
[[ "$MOUSE_ACTION_KEY" == f ]] || fail 'click did not dispatch Find'
handle_mouse_event $'\e[<0;2;22m'
[[ -z "$MOUSE_ACTION_KEY" ]] || fail 'release dispatched action'
handle_mouse_event $'\e[<2;2;22M'
[[ -z "$MOUSE_ACTION_KEY" ]] || fail 'right click dispatched action'
handle_mouse_event $'\e[<0;1;22M'
[[ -z "$MOUSE_ACTION_KEY" ]] || fail 'blank footer dispatched action'
RESIZE_PENDING=1
handle_mouse_event $'\e[<0;2;22M'
[[ -z "$MOUSE_ACTION_KEY" ]] || fail 'stale resize coordinates dispatched action'
RESIZE_PENDING=0

PREVIEW_MODE=disabled
read_key() { local k; IFS= read -r k || k=q; printf '%s' "$k"; }
values=(one two three)
labels=(One Two Three)
draw_option_menu Title one 0 0 values labels 0 >/dev/null
down_x="$(find_hit 22 j)"
select_x="$(find_hit 22 ' ')"
back_x="$(find_hit 22 $'\e')"
option_menu Title one values labels 0 b <<< "$(printf '\e[<0;%s;22M\n\e[<0;%s;22M' "$down_x" "$select_x")" >/dev/null
[[ "$OPTION_MENU_VALUE" == two ]] || fail 'menu click did not move and select'
if option_menu Title one values labels 0 b <<< "$(printf '\e[<0;%s;22M' "$back_x")" >/dev/null; then fail 'menu Back click did not cancel'; fi
option_menu Title one values labels 0 b <<< $'\e[<0;3;7M' >/dev/null
[[ "$OPTION_MENU_VALUE" == three ]] || fail 'menu row click did not select'
# Use a disposable cache to exercise the actual confirmation and purge path.
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
THUMB_CACHE_DIR="$TMP/thumbs"
mkdir -p "$THUMB_CACHE_DIR/subdir"
msg() { STATUS_MSG="$*"; }
seed_cache() {
  touch "$THUMB_CACHE_DIR/image.png" "$THUMB_CACHE_DIR/image.six" \
    "$THUMB_CACHE_DIR/keep.txt" "$THUMB_CACHE_DIR/subdir/keep.png"
}
seed_cache
values=(no yes)
labels=('No - keep cached previews' 'Yes - clear cached previews')
rendered="$(draw_option_menu 'Clear cache?' no 0 0 values labels 0 'Regeneration may be slow.')"
[[ "$rendered" == *'No - keep cached previews'$'\e[22m\e[1m n\e[22m'* ]] || fail 'No shortcut position'
[[ "$rendered" == *'Yes - clear cached previews'$'\e[22m\e[1m y\e[22m'* ]] || fail 'Yes shortcut position'
for cancel in n N $'\r' ' ' b q $'\e' x $'\e[<0;3;5M'; do
  NEED_FULL_REDRAW=0
  purge_preview_cache <<< "$cancel" >/dev/null
  [[ -f "$THUMB_CACHE_DIR/image.png" && -f "$THUMB_CACHE_DIR/image.six" ]] || fail 'cancel deleted cache'
  [[ "$STATUS_MSG" == "Cache unchanged" && "$NEED_FULL_REDRAW" == 1 ]] || fail 'cancel did not restore browser'
done
for confirm in y Y 2 $'j\n ' $'\e[<0;3;6M'; do
  seed_cache
  NEED_FULL_REDRAW=0
  purge_preview_cache <<< "$confirm" >/dev/null
  [[ ! -e "$THUMB_CACHE_DIR/image.png" && ! -e "$THUMB_CACHE_DIR/image.six" ]] || fail 'confirmed purge did not remove previews'
  [[ -f "$THUMB_CACHE_DIR/keep.txt" && -f "$THUMB_CACHE_DIR/subdir/keep.png" ]] || fail 'purge exceeded cache scope'
  [[ "$STATUS_MSG" == "Cleared preview cache" && "$NEED_FULL_REDRAW" == 1 ]] || fail 'confirmed purge status'
done
THUMB_CACHE_DIR="$TMP/missing"
purge_preview_cache <<< y >/dev/null
[[ "$STATUS_MSG" == "Could not clear all cached previews" ]] || fail 'purge failure reported success'
printf 'PASS: clickable browser controls, menu actions and cache confirmation\n'
