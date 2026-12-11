#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C.UTF-8
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/awtwall"
fail() { printf 'FAIL: %s\n' "$*" >&2; return 1; }
for fn in draw_tile_labels mouse_tile_index_at calc_grid page_start_for_sel render_tile_x render_tile_y; do
  definition="$(awk -v fn="$fn" 'index($0, fn "() {") == 1 { found=1 } found { print } found && /}[[:space:]]*$/ && ($0 == "}" || index($0, fn "() {") == 1) { exit }' "$APP")"
  [[ -n "$definition" ]] || fail "Missing function: $fn"
  eval "$definition"
done
# Exercise the same geometry initialization used by the application.
geometry="$(awk '/^# Geometry safety:/ { found=1 } /^THUMB_STYLE_VERSION=/ { found=0 } found { print }' "$APP")"
[[ -n "$geometry" ]] || fail 'missing geometry initialization'
CELL_W=10; CELL_H=0; THUMB_CH_W=24; THUMB_CH_H=6; GAP_W=1; GAP_H=0
eval "$geometry"
[[ "$CELL_W" == 24 && "$CELL_H" == 9 ]] || fail 'default grid did not recover one row'
CELL_H=12
eval "$geometry"
[[ "$CELL_H" == 12 ]] || fail 'custom cell height not preserved'
CELL_H=9
TOP_LINES=4; BOTTOM_LINES=3
term_cols() { printf '80'; }
LINES_TEST=34
WALLPICKER_CELL_H=0
term_lines() { printf '%s' "$LINES_TEST"; }
ui_goto() { printf '\e[%s;%sH' "$1" "$2"; }
ui_rev() { printf '\e[7m'; }
ui_dim() { printf '\e[2m'; }
ui_color_reset() { printf '\e[0m'; }
FILES=(/wall/abcdefghijklmnopqrstuvwxyz.jpeg /wall/画像画像画像画像画像画像.png /wall/a.mp4 /wall/b.gif)
SEL=0
calc_grid
[[ "$GRID_COLS" == 3 && "$GRID_ROWS" == 3 && "$PAGE_SIZE" == 9 ]] || fail 'compact grid capacity'
rendered="$(draw_tile_labels 0 0)"
[[ "$rendered" == $'\e[11;1H\e[7m> 1. abcdefghijklmn JPEG\e[0m' ]] || fail "single selected label: $rendered"
rendered="$(draw_tile_labels 1 0)"
[[ "$rendered" == $'\e[11;26H'*$'\e[2m PNG\e[0m' ]] || fail 'format missing on unselected Unicode label'
plain="$(printf '%s' "$rendered" | sed -E $'s/\e\\[[0-9;]*[Hm]//g')"
[[ "$(printf '%s' "$plain" | wc -L)" == 24 ]] || fail 'Unicode label width'
[[ "$plain" != *.png* ]] || fail 'extension repeated'
[[ "$(mouse_tile_index_at 11 24)" == 0 ]] || fail 'format not clickable'
if mouse_tile_index_at 12 24 >/dev/null; then fail 'vertical gap is clickable'; fi
if mouse_tile_index_at 11 25 >/dev/null; then fail 'horizontal gap is clickable'; fi
[[ "$(mouse_tile_index_at 14 1)" == 3 ]] || fail 'next compact row not clickable'
# Sweep realistic heights: every row stays within the grid and all
# inter-row/footer gaps differ by at most one cell.
FILES=()
for (( i=0; i<300; i++ )); do FILES+=("/wall/$i.png"); done
for (( LINES_TEST=15; LINES_TEST<=64; LINES_TEST++ )); do
  calc_grid
  [[ "$GRID_ROWS" == "$(( (LINES_TEST - 7) / 8 ))" ]] || fail 'adaptive row count'
  min_gap=999; max_gap=0
  for (( gr=0; gr<GRID_ROWS; gr++ )); do
    y="${GRID_ROW_Y[$gr]}"
    if (( gr+1 < GRID_ROWS )); then next="${GRID_ROW_Y[$((gr+1))]}"; else next=$(( LINES_TEST - BOTTOM_LINES + 1 )); fi
    gap=$(( next - y - THUMB_CH_H - 1 ))
    (( gap >= 1 )) || fail 'preview or label overlaps next row/footer'
    if (( gap < min_gap )); then min_gap=$gap; fi
    if (( gap > max_gap )); then max_gap=$gap; fi
  done
  (( max_gap - min_gap <= 1 )) || fail 'uneven spacing'
  [[ "$(mouse_tile_index_at "$(( GRID_ROW_Y[GRID_ROWS-1] + THUMB_CH_H ))" 24)" == "$(( (GRID_ROWS-1)*GRID_COLS ))" ]] || fail 'last label hit mismatch'
  if mouse_tile_index_at "$(( GRID_ROW_Y[GRID_ROWS-1] + THUMB_CH_H + 1 ))" 24 >/dev/null; then fail 'footer gap clickable'; fi
done
LINES_TEST=39
calc_grid
[[ "$GRID_ROWS" == 4 && "$PAGE_SIZE" == 12 ]] || fail 'extra full row not fitted'
[[ "$(render_tile_y 3)" == 29 ]] || fail 'fourth row misplaced'
LINES_TEST=38
calc_grid
[[ "$GRID_ROWS" == 3 && "$(render_tile_y 1)" == 15 && "$(render_tile_y 2)" == 25 ]] || fail 'redistributed positions'
[[ "$(mouse_tile_index_at 15 1)" == 3 ]] || fail 'redistributed tile click'
if mouse_tile_index_at 14 1 >/dev/null; then fail 'redistributed gap clickable'; fi
SEL=12
[[ "$(mouse_tile_index_at 5 1)" == 9 ]] || fail 'page offset mismatch'
SEL=0
WALLPICKER_CELL_H=12; CELL_H=12; GAP_H=1
LINES_TEST=46
calc_grid
[[ "$GRID_ROWS" == 3 && "$(render_tile_y 1)" == 18 ]] || fail 'custom spacing not preserved'
WALLPICKER_CELL_H=0; CELL_H=9; GAP_H=0
LINES_TEST=14
calc_grid
if mouse_tile_index_at 5 1 >/dev/null; then fail 'short-window hidden tile clickable'; fi
printf 'PASS: compact thumbnail labels, adaptive grid spacing and hit testing\n'
