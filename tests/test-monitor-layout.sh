#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/awtwall"
fail() { printf 'FAIL: %s\n' "$*" >&2; return 1; }
for fn in calculate_monitor_layout draw_monitor_layout option_menu_layout_index_at draw_option_menu; do
  definition="$(awk -v fn="$fn" '$0 == fn "() {" { found=1 } found { print } found && /^}/ { exit }' "$APP")"
  [[ -n "$definition" ]] || fail "Missing $fn"
  eval "$definition"
done
CHAR_PX_W=8; CHAR_PX_H=16
DISPLAY_LAYOUT_AVAILABLE=1
DISPLAY_SOURCE=fixture
DISPLAY_FOCUSED=DP-1
DISPLAY_CHOICES=('All displays' DP-1 DP-2 DP-3)
DISPLAY_GEOMETRIES=('' '-1920:0:1920:1080' '0:-360:2560:1440' '2560:-840:1080:1920')
DISPLAY_LABELS=('All displays' DP-1 DP-2 DP-3)
COLS=160; LINES=48
term_cols() { printf '%s' "$COLS"; }
term_lines() { printf '%s' "$LINES"; }
ui_goto() { :; }; ui_clear() { :; }; ui_clear_line() { :; }
ui_dim() { :; }; ui_bold() { :; }; ui_rev() { :; }; ui_color_reset() { :; }
ui_action_row() { :; }

calculate_monitor_layout 5 30 160
[[ "${#OPTION_MENU_LAYOUT_HIT_INDEX[@]}" == 3 ]] || fail 'missing monitors'
left=("${OPTION_MENU_LAYOUT_HIT_COL_START[@]}")
right=("${OPTION_MENU_LAYOUT_HIT_COL_END[@]}")
top=("${OPTION_MENU_LAYOUT_HIT_ROW_START[@]}")
bottom=("${OPTION_MENU_LAYOUT_HIT_ROW_END[@]}")
(( right[0] < left[1] && right[1] < left[2] )) || fail 'horizontal arrangement'
(( top[2] < top[1] && top[1] < top[0] )) || fail 'vertical arrangement'
(( bottom[0] == bottom[1] && bottom[1] == bottom[2] )) || fail 'bottom alignment'
for (( j=0; j<3; j++ )); do
  (( left[j]>=1 && right[j]<=160 && top[j]>=5 && bottom[j]<=34 )) || fail 'out of bounds'
  [[ "$(option_menu_layout_index_at "${top[$j]}" "${left[$j]}")" == "$((j+1))" ]] || fail 'left hit'
  [[ "$(option_menu_layout_index_at "${bottom[$j]}" "${right[$j]}")" == "$((j+1))" ]] || fail 'right hit'
  IFS=: read -r x y w h <<<"${DISPLAY_GEOMETRIES[$((j+1))]}"
  bw=$(( right[j]-left[j]+1 )); bh=$(( bottom[j]-top[j]+1 ))
  # One cell of rounding error in each dimension is allowed.
  delta=$(( bw*CHAR_PX_W*h - bh*CHAR_PX_H*w ))
  (( delta < 0 )) && delta=$(( -delta ))
  (( delta <= CHAR_PX_W*h + CHAR_PX_H*w )) || fail 'aspect ratio distorted'
done
large_width=$(( right[1]-left[1]+1 ))
calculate_monitor_layout 5 12 80
(( OPTION_MENU_LAYOUT_HIT_COL_END[1]-OPTION_MENU_LAYOUT_HIT_COL_START[1]+1 < large_width )) || fail 'smaller window did not scale'
(( OPTION_MENU_LAYOUT_BOTTOM <= 16 )) || fail 'small window overflow'
draw_option_menu 'Select display target' DP-1 1 0 DISPLAY_CHOICES DISPLAY_LABELS 1 >/dev/null
(( OPTION_MENU_LIST_START > OPTION_MENU_LAYOUT_BOTTOM && OPTION_MENU_LIST_END < LINES-2 )) || fail 'list overlaps map or footer'
[[ "$OPTION_MENU_VISIBLE_ROWS" == 4 ]] || fail 'list space lost'
# No stale clickable diagram after resize below the minimum.
COLS=12; LINES=12
draw_option_menu 'Select display target' DP-1 1 0 DISPLAY_CHOICES DISPLAY_LABELS 1 >/dev/null
[[ "${#OPTION_MENU_LAYOUT_HIT_INDEX[@]}" == 0 && "$OPTION_MENU_LIST_START" == 5 ]] || fail 'small menu did not fall back'
if option_menu_layout_index_at 5 5 >/dev/null; then fail 'stale hitbox'; fi
# Mirrored/overlapping layouts must not have ambiguous hitboxes.
DISPLAY_GEOMETRIES=('' '0:0:1920:1080' '0:0:1920:1080' '')
if calculate_monitor_layout 5 20 120; then fail 'ambiguous overlap accepted'; fi
[[ "${#OPTION_MENU_LAYOUT_HIT_INDEX[@]}" == 0 ]] || fail 'partial hitboxes after rejection'
# Single portrait display and non-default terminal aspect.
DISPLAY_GEOMETRIES=('' '0:0:1080:1920' '' '')
CHAR_PX_W=10; CHAR_PX_H=20
calculate_monitor_layout 5 20 120
bw=$(( OPTION_MENU_LAYOUT_HIT_COL_END[0]-OPTION_MENU_LAYOUT_HIT_COL_START[0]+1 ))
bh=$(( OPTION_MENU_LAYOUT_HIT_ROW_END[0]-OPTION_MENU_LAYOUT_HIT_ROW_START[0]+1 ))
[[ "$bw" == 22 && "$bh" == 20 ]] || fail 'portrait aspect'
printf 'PASS: responsive proportional monitor layout and hitboxes\n'
