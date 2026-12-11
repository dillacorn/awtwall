#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/awtwall"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
fail() { printf 'FAIL: %s\n' "$*" >&2; return 1; }

# Run actual cleanup and signal traps in a separate Bash process. Self-signals
# exercise the real trap without touching the parent or a live desktop.
for fn in cleanup on_signal; do
  awk -v fn="$fn" '$0 == fn "() {" { found=1 } found { print } found && /^}/ { exit }' "$APP" >> "$TMP/harness"
done
grep -E '^trap (cleanup EXIT|.*on_signal.* (INT|TERM|HUP))$' "$APP" >> "$TMP/harness"
cat >> "$TMP/harness" <<'HARNESS'
UI_ACTIVE=1
WALLPICKER_ALT_SCREEN="$2"
ui_leave() { printf 'leave\n'; UI_ACTIVE=0; }
update_focus_state() { printf 'focus\n'; }
save_state() { printf 'save\n'; }
kill -s "$1" "$BASHPID"
printf 'continued\n'
HARNESS
for pair in INT:130 TERM:143 HUP:129; do
  signal="${pair%:*}"
  expected="${pair#*:}"
  for alt in 0 1; do
    rc=0
    output="$(bash "$TMP/harness" "$signal" "$alt")" || rc=$?
    [[ "$rc" == "$expected" ]] || fail "$signal exit status $rc"
    if (( alt == 1 )); then
      [[ "$output" == $'leave\nfocus\nsave' ]] || fail "$signal alternate screen cleanup: $output"
    else
      [[ "$output" == $'leave\n\e[2J\e[Hfocus\nsave' ]] || fail "$signal normal screen cleanup: $output"
    fi
  done
done
printf 'PASS: signals terminate picker with one cleanup and preserve alternate screen\n'
