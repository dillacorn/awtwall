#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
APP="$ROOT/awtwall"
definition="$(awk '$0 == "resolve_icon_style() {" { found=1 } found { print } found && /^}/ { exit }' "$APP")"
[[ -n "$definition" ]]
eval "$definition"
have() { [[ "$1" == fc-list && "$available" == 1 ]]; }
fc-list() {
  [[ "$*" == '--format %{family}\n' ]] || return 2
  printf '%s\n' "$fixture_families"
  return "$status"
}
check() {
  WALLPICKER_ICONS="$1"
  available="$2"
  fixture_families="$3"
  status="$4"
  resolve_icon_style
  [[ "$WALLPICKER_ICONS" == "$5" ]] || {
    printf 'FAIL: expected %s, got %s\n' "$5" "$WALLPICKER_ICONS" >&2
    return 1
  }
}
check auto 1 'NotoSansM Nerd Font Mono' 0 nerd
check auto 1 'Symbols Nerd Font Mono' 0 nerd
check auto 1 'FiraCode Nerd Font' 0 nerd
check auto 1 'DejaVu Sans Mono' 0 unicode
check auto 1 'NotNerd Font Fake' 0 unicode
check auto 1 'Example Nerd Fontastic' 0 unicode
check auto 0 'NotoSansM Nerd Font Mono' 0 unicode
check auto 1 'NotoSansM Nerd Font Mono' 1 unicode
check unicode 1 'NotoSansM Nerd Font Mono' 0 unicode
check nerd 0 '' 1 nerd
# Verify the real argument parser applies CLI precedence.
definition="$(awk '$0 == "parse_args() {" { found=1 } found { print } found && /^}/ { exit }' "$APP")"
[[ -n "$definition" ]]
eval "$definition"
WALLPICKER_ICONS=nerd
parse_args --icons unicode
[[ "$WALLPICKER_ICONS" == unicode ]]
WALLPICKER_ICONS=unicode
parse_args --icons auto
[[ "$WALLPICKER_ICONS" == auto ]]
printf '%s\n' 'PASS: automatic Nerd Font detection, fallback and explicit overrides'
