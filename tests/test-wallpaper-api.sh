#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/awtwall"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/home" XDG_CURRENT_DESKTOP=umbriel
export PATH="$tmp/bin:$PATH" TEST_LOG="$tmp/calls"
mkdir -p "$HOME/.config/awtwall" "$tmp/bin"
state="$HOME/.config/awtwall/backend_state.tsv"
settings="$HOME/.config/awtwall/state.conf"
old="$tmp/old.png"
other="$tmp/other.gif"
new="$tmp/new \"quoted\" image.png"
bad="$tmp/fail.png"
touch "$old" "$other" "$new" "$bad"
printf 'backend\tswww\nDP-1\t%s\nDP-2\t%s\nDP-9\t%s\n' "$old" "$other" "$old" >"$state"
printf 'BACKEND=swww\nDISPLAY_TARGET=%q\nPOST_EXEC_ENABLED=1\nPOST_EXEC_CMD=%q\n' 'All displays' 'touch "$HOME/hook-ran"' >"$settings"
cp "$settings" "$tmp/settings-before"
cat >"$tmp/bin/umbriel" <<'MOCK'
#!/usr/bin/env bash
[[ "$*" == 'outputs --json' ]] || exit 1
printf '%s\n' '[{"name":"DP-1","enabled":true},{"name":"DP-2","enabled":true},{"name":"DP-9","enabled":false}]'
MOCK
cat >"$tmp/bin/swww" <<'MOCK'
#!/usr/bin/env bash
if [[ "$1" == query ]]; then printf '%s\n' 'DP-1: mock' 'DP-2: mock'; exit 0; fi
[[ "$1" == img && "$2" == --outputs ]] || exit 1
printf '%s\t%s\n' "$3" "${@: -1}" >>"$TEST_LOG"
sleep 0.2
[[ "${@: -1}" != */fail.png ]]
MOCK
printf '#!/bin/sh\nexit 1\n' >"$tmp/bin/swww-daemon"
printf '#!/bin/sh\nexit 1\n' >"$tmp/bin/pgrep"
chmod +x "$tmp/bin/"*
run() { bash "$APP" "$@"; }
reject() {
  if run "$@" >"$tmp/stdout" 2>"$tmp/stderr"; then printf 'unexpected success: %s\n' "$*" >&2; return 1; fi
  [[ ! -s "$tmp/stdout" && -s "$tmp/stderr" ]]
}
mkdir -p "$tmp/custom wallpapers"
printf 'WALL_DIR=%q\n' "$tmp/custom wallpapers" >>"$settings"
cp "$settings" "$tmp/settings-before"
run --wallpaper-directory | jq -e --arg p "$tmp/custom wallpapers" '.schema==1 and .source=="awtwall-config" and .path==$p' >/dev/null
reject --wallpaper-directory --version
reject --select-only --wallpaper-directory
cmp "$settings" "$tmp/settings-before"
[[ ! -e "$TEST_LOG" ]]
# Missing or absent saved directories fall back to the built-in default, and
# the API never creates directories, caches, or runs post-apply hooks.
mv "$settings" "$tmp/custom-settings"
run --wallpaper-directory | jq -e --arg p "$HOME/Pictures/wallpapers" '
  .schema==1 and .source=="awtwall-config" and .path==$p' >/dev/null
printf 'WALL_DIR=%q\n' "$tmp/removed wallpapers" >>"$settings"
run --wallpaper-directory | jq -e --arg p "$HOME/Pictures/wallpapers" '
  .schema==1 and .source=="awtwall-config" and .path==$p' >/dev/null
[[ ! -e "$tmp/removed wallpapers" && ! -e "$HOME/Pictures/wallpapers" && ! -e "$HOME/.cache/awtwall" ]]
# A non-absolute saved directory fails closed without success JSON. The
# directory must exist relative to the working directory because load_state
# replaces only missing directories with the built-in default.
mkdir -p "$tmp/relcwd/wallpapers"
printf 'WALL_DIR=wallpapers\n' >"$settings"
if (cd "$tmp/relcwd" && run --wallpaper-directory) >"$tmp/stdout" 2>"$tmp/stderr"; then
  printf 'unexpected success: relative --wallpaper-directory\n' >&2
  exit 1
fi
[[ ! -s "$tmp/stdout" && -s "$tmp/stderr" ]]
mv "$tmp/custom-settings" "$settings"
cmp "$settings" "$tmp/settings-before"
[[ ! -e "$HOME/hook-ran" ]]
cp "$state" "$tmp/original"
run --wallpaper-state | jq -e --arg old "$old" --arg other "$other" '
  .schema==1 and .source=="awtwall-saved" and
  .outputs==[{"output":"DP-1","path":$old,"backend":"swww","connected":true},
  {"output":"DP-2","path":$other,"backend":"swww","connected":true},
  {"output":"DP-9","path":$old,"backend":"swww","connected":false}]' >/dev/null
cmp "$state" "$tmp/original"
[[ ! -e "$TEST_LOG" ]]
run --apply-wallpaper "$new" --output DP-1 | jq -e --arg p "$new" '.schema==1 and .ok and .output=="DP-1" and .path==$p and .backend=="swww"' >/dev/null
[[ "$(cat "$TEST_LOG")" == "DP-1"$'\t'"$new" ]]
run --wallpaper-state | jq -e --arg p "$new" --arg other "$other" '.outputs[0].path==$p and .outputs[1].path==$other and .outputs[2].connected==false' >/dev/null
cp "$state" "$tmp/applied"
reject --apply-wallpaper "$bad" --output DP-1
cmp "$state" "$tmp/applied"
[[ "$(tail -n 1 "$TEST_LOG")" == "DP-1"$'\t'"$new" ]]
cp "$TEST_LOG" "$tmp/calls-before"
reject --apply-wallpaper "$new" --output DP-9
reject --apply-wallpaper "$new" --output 'All displays'
reject --apply-wallpaper "$new" --output ALL
reject --apply-wallpaper "$new" --output 'DP-1,DP-2'
reject --apply-wallpaper "$new" --output DP-1 --output DP-2
reject --apply-wallpaper "$tmp/missing.png" --output DP-1
reject --apply-wallpaper "relative.png" --output DP-1
invalid="$tmp/tab"$'\t'"name.png"
touch "$invalid"
reject --apply-wallpaper "$invalid" --output DP-1
reject --apply-wallpaper "$new" --output DP-1 --backend mpvpaper
reject --apply-wallpaper "$new" --output DP-1 --backend bogus
reject --apply-wallpaper "$new" --output DP-1 --select-only
reject --wallpaper-state --version
reject --apply-wallpaper "$new"
cmp "$TEST_LOG" "$tmp/calls-before"
cmp "$state" "$tmp/applied"
cmp "$settings" "$tmp/settings-before"
[[ ! -e "$HOME/hook-ran" ]]
help="$(run --help)"
grep -q -- '--select-only' <<<"$help"
printf 'PASS: wallpaper API snapshot, exact apply, recovery and isolation\n'

# An installed hyprpaper must not be selected in Umbriel solely from saved state.
printf 'backend\thyprpaper\nDP-1\thyprpaper\t%s\nDP-2\tswww\t%s\n' "$old" "$other" >"$state"
printf '#!/bin/sh\nexit 1\n' >"$tmp/bin/hyprpaper"
cat >"$tmp/bin/hyprctl" <<'MOCK'
#!/usr/bin/env bash
case "$*" in
  '-j monitors') printf '%s\n' '[{"name":"DP-1","width":1920,"height":1080,"focused":true},{"name":"DP-2","width":1920,"height":1080}]' ;;
  *) printf '%s\n' "$*" >>"$TEST_LOG"
     if [[ "$*" == *fail.png* ]]; then printf 'invalid wallpaper\n'; else printf 'ok\n'; fi ;;
esac
MOCK
chmod +x "$tmp/bin/hyprpaper" "$tmp/bin/hyprctl"
reject --apply-wallpaper "$new" --output DP-1 --backend hyprpaper
run --apply-wallpaper "$new" --output DP-1 | jq -e '.backend=="swww"' >/dev/null
# Misplaced modes fail without falling through to legacy argument handling.
cp "$settings" "$tmp/settings-before"
reject --output DP-2 --apply-wallpaper "$new"
reject --select-only --wallpaper-state
cmp "$settings" "$tmp/settings-before"
# Empty saved map exposes active outputs with unknown selections.
mv "$state" "$tmp/backup-state"
run --wallpaper-state | jq -e '.outputs | length==2 and all(.[]; .connected and .path==null and .backend==null)' >/dev/null
[[ ! -e "$state" ]]
mv "$tmp/backup-state" "$state"
# Hyprpaper can return an error on stdout despite status zero. Require its ACK.
export XDG_CURRENT_DESKTOP=Hyprland
printf '#!/bin/sh\nexit 0\n' >"$tmp/bin/pgrep"
printf 'backend\thyprpaper\nDP-1\thyprpaper\t%s\nDP-2\tswww\t%s\n' "$old" "$other" >"$state"
run --apply-wallpaper "$new" --output DP-1 --backend hyprpaper | jq -e '.backend=="hyprpaper"' >/dev/null
cp "$state" "$tmp/applied-hypr"
reject --apply-wallpaper "$bad" --output DP-1 --backend hyprpaper
cmp "$state" "$tmp/applied-hypr"
grep -Fq "hyprpaper wallpaper DP-1, $new" "$TEST_LOG"
cp "$TEST_LOG" "$tmp/calls-before"
reject --apply-wallpaper "$new" --output DP-1 --backend swww
cmp "$TEST_LOG" "$tmp/calls-before"
cmp "$state" "$tmp/applied-hypr"
printf 'PASS: wallpaper API compositor selection and strict hyprpaper acknowledgment\n'
