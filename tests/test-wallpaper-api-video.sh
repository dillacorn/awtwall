#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/awtwall"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
# Exercise real dispatch, backend choice, state writer and rollback with
# simulated process/backend primitives. Never signal a real desktop process.
extract() {
  awk -v fn="$1" '$0 == fn "() {" { on=1 } on {print} on && $0=="}" {exit}' "$APP"
}
for fn in normalize_backend_name default_still_backend backend_state_read \
  backend_state_output_backend_for backend_state_write file_kind_for_path \
  wallpaper_cli_error wallpaper_cli_read wallpaper_cli_compatible \
  wallpaper_cli_valid_path wallpaper_cli_backend_available wallpaper_cli_backend_ready \
  wallpaper_cli_backend_apply wallpaper_cli_recover wallpaper_cli_apply; do
  body="$(extract "$fn")"
  [[ -n "$body" ]]
  eval "$body"
done
CONFIG_DIR="$tmp/config"
BACKEND_STATE_FILE="$CONFIG_DIR/backend_state.tsv"
mkdir -p "$CONFIG_DIR"
declare -A BACKEND_STATE_MAP=() BACKEND_STATE_OUTPUT_BACKEND_MAP=()
declare -A mock_pid=() mock_path=()
declare -a DISPLAY_CHOICES=()
BACKEND_STATE_BACKEND=""
BACKEND=swww
SWWW_CMD=mock_swww
next_pid=100
blocked=0
write_fail=0
old="$tmp/old.png"
other="$tmp/other.mp4"
video="$tmp/first.mp4"
second="$tmp/second.mp4"
bad="$tmp/fail.mp4"
still="$tmp/still.gif"
touch "$old" "$other" "$video" "$second" "$bad" "$still"
printf 'backend\tswww\nDP-1\tswww\t%s\nDP-2\tmpvpaper\t%s\n' "$old" "$other" >"$BACKEND_STATE_FILE"
mock_pid[DP-2]=20
mock_path[DP-2]="$other"
wallpaper_cli_inventory() {
  DISPLAY_CHOICES=("All displays" DP-1 DP-2)
  DISPLAY_SOURCE=Umbriel
}
backend_is_available() { [[ "$1" == swww || "$1" == mpvpaper ]]; }
is_hyprpaper_running() { return 1; }
mock_swww() { [[ "$1" == query ]]; }
swww_apply_output() { printf 'still:%s:%s\n' "$1" "$2" >>"$tmp/log"; }
hyprpaper_apply_output() { printf 'unexpected hyprpaper\n' >&2; return 1; }
wallpaper_cli_mpv_scan() {
  (( blocked == 0 )) || return 1
  CLI_MPV_PID="${mock_pid[$1]:-}"
  CLI_MPV_PATH="${mock_path[$1]:-}"
}
wallpaper_cli_mpv_stop() {
  [[ "${mock_pid[$1]:-}" == "$2" && "${mock_path[$1]:-}" == "$3" ]] || return 1
  printf 'stop:%s:%s\n' "$1" "$3" >>"$tmp/log"
  unset 'mock_pid[$1]' 'mock_path[$1]'
}
start_mpvpaper_detached() {
  printf 'start:%s:%s\n' "$1" "$2" >>"$tmp/log"
  [[ "$2" != "$bad" ]] || return 1
  (( next_pid += 1 ))
  mock_pid["$1"]="$next_pid"
  mock_path["$1"]="$2"
}
mv() {
  if (( write_fail == 1 )); then return 1; fi
  command mv "$@"
}
ok() {
  if ! wallpaper_cli_apply "$1" DP-1 "${2:-}" >"$tmp/result"; then
    printf 'expected successful application: %s\n' "$1" >&2
    return 1
  fi
  jq -e --arg p "$1" '.schema==1 and .ok and .output=="DP-1" and .path==$p' "$tmp/result" >/dev/null
}
reject() {
  if wallpaper_cli_apply "$1" DP-1 "${2:-}" >"$tmp/result" 2>"$tmp/error"; then
    printf 'expected failure: %s\n' "$1" >&2
    return 1
  fi
  [[ ! -s "$tmp/result" && -s "$tmp/error" ]]
}
ok "$video"
[[ "${mock_path[DP-1]}" == "$video" && "${mock_path[DP-2]}" == "$other" ]]
ok "$second" mpvpaper
[[ "${mock_path[DP-1]}" == "$second" && "${mock_pid[DP-2]}" == 20 ]]
cp "$BACKEND_STATE_FILE" "$tmp/before"
reject "$bad"
cmp "$BACKEND_STATE_FILE" "$tmp/before"
[[ "${mock_path[DP-1]}" == "$second" ]]
grep -Fq 'Previous selection reapplied' "$tmp/error"
# A successful backend call followed by a failed atomic state write must roll
# back the target, not acknowledge success or rewrite the other output.
write_fail=1
reject "$video"
write_fail=0
cmp "$BACKEND_STATE_FILE" "$tmp/before"
[[ "${mock_path[DP-1]}" == "$second" && "${mock_pid[DP-2]}" == 20 ]]
grep -Fq 'Could not persist wallpaper selection' "$tmp/error"
ok "$still" awww
[[ -z "${mock_pid[DP-1]:-}" && "${mock_pid[DP-2]}" == 20 ]]
[[ "$(tail -n 2 "$tmp/log")" == "still:DP-1:$still"$'\n'"stop:DP-1:$second" ]]
backend_state_read
[[ "${BACKEND_STATE_MAP[DP-1]}" == "$still" && "${BACKEND_STATE_OUTPUT_BACKEND_MAP[DP-1]}" == swww ]]
[[ "${BACKEND_STATE_MAP[DP-2]}" == "$other" && "${BACKEND_STATE_OUTPUT_BACKEND_MAP[DP-2]}" == mpvpaper ]]
cp "$BACKEND_STATE_FILE" "$tmp/before"
cp "$tmp/log" "$tmp/log-before"
blocked=1
reject "$video"
blocked=0
cmp "$BACKEND_STATE_FILE" "$tmp/before"
cmp "$tmp/log" "$tmp/log-before"
mock_pid[DP-1]=99
mock_path[DP-1]="$video"
reject "$second"
cmp "$tmp/log" "$tmp/log-before"
cmp "$BACKEND_STATE_FILE" "$tmp/before"
if grep -Fq ':DP-2:' "$tmp/log"; then
  printf 'other monitor was touched\n' >&2
  exit 1
fi
printf 'PASS: simulated video replacement, rollback, persistence failure and per-output isolation\n'
