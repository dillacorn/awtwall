#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/awtwall"
for fn in prompt_line do_find_prompt do_dir_prompt do_post_exec_prompt; do
  definition="$(awk -v fn="$fn" '$0 == fn "() {" { found=1 } found { print } found && /^}/ { exit }' "$APP")"
  [[ -n "$definition" ]] || { printf 'Missing function: %s\n' "$fn" >&2; exit 1; }
  eval "$definition"
done
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
LOG="$TMP/order"
fail() { printf 'FAIL: %s\n' "$*" >&2; return 1; }
mouse_disable() { printf 'disable\n' >> "$LOG"; }
discard_prompt_input() { printf 'drain\n' >> "$LOG"; }
tty_raw_off() { printf 'cooked\n' >> "$LOG"; }
tty_raw_on() { printf 'raw\n' >> "$LOG"; }
mouse_enable() { printf 'enable\n' >> "$LOG"; }
term_lines() { printf '24'; }
ui_goto() { :; }
ui_clear_line() { :; }
: > "$LOG"
result="$(prompt_line 'Find: ' old <<< ' new value ' 2>/dev/null)"
[[ "$result" == 'new value' ]] || fail 'valid text changed'
[[ "$(cat "$LOG")" == $'disable\ndrain\ncooked\nraw\nenable' ]] || fail 'mouse/tty ordering'
: > "$LOG"
if prompt_line 'Find: ' old <<< $'abc\e[<0;24;2m' >/dev/null 2>&1; then fail 'accepted mouse report'; fi
[[ "$(cat "$LOG")" == $'disable\ndrain\ncooked\nraw\nenable' ]] || fail 'invalid input did not restore terminal'
if prompt_line 'Find: ' old </dev/null >/dev/null 2>&1; then fail 'EOF accepted'; fi
[[ -z "$(prompt_line 'Find: ' old <<< '' 2>/dev/null)" ]] || fail 'empty input changed'
discard_prompt_input() { printf 'drain\n' >> "$LOG"; return 1; }
: > "$LOG"
if prompt_line 'Find: ' old <<< 'abc' >/dev/null 2>&1; then fail 'accepted input after drain limit'; fi
[[ "$(cat "$LOG")" == $'disable\ndrain\nraw\nenable' ]] || fail 'drain failure did not restore terminal'

# All three callers must leave current state unchanged if input is rejected.
prompt_line() { return 1; }
msg() { STATUS_MSG="$*"; }
draw_status_bars() { :; }
sanitize_text() { printf '%s' "$1"; }
save_state() { fail 'cancelled prompt persisted state'; }
FILTER_QUERY=old; WALL_DIR=/old; POST_EXEC_ALLOWED=1; POST_EXEC_ENABLED=1; POST_EXEC_CMD='true'
NEED_FULL_REDRAW=0
do_find_prompt
[[ "$FILTER_QUERY" == old && "$NEED_FULL_REDRAW" == 1 ]] || fail 'cancelled search changed state'
NEED_FULL_REDRAW=0
do_dir_prompt
[[ "$WALL_DIR" == /old && "$NEED_FULL_REDRAW" == 1 ]] || fail 'cancelled folder changed state'
NEED_FULL_REDRAW=0
do_post_exec_prompt
[[ "$POST_EXEC_CMD" == true && "$POST_EXEC_ENABLED" == 1 && "$NEED_FULL_REDRAW" == 1 ]] || fail 'cancelled hook changed state'
printf 'PASS: prompt mouse isolation and rejected input preservation\n'
