# awtwall usage reference

[Back to README](README.md)

## Launch options

```text
-d, --dir PATH          Wallpaper directory (default: ~/Pictures/wallpapers)
-n, --non-recursive     Disable recursive scanning
-r, --recursive         Enable recursive scanning
-b, --backend NAME      swww | hyprpaper | mpvpaper
-o, --output NAME       Target display name or "All displays"
--type NAME             all | images | gif | mp4
--random                Randomize the focused display
--random-current        Randomize the focused display
--random-all            Apply one random wallpaper to all displays
--random-all-different  Apply different random wallpapers to all displays
--no-mpvpaper           Random CLI actions skip .mp4 files
--no-sixel              Disable image previews (UI only)
--alt-screen            Use alternate screen buffer
--icons STYLE           auto (default) | unicode | nerd (Nerd Font Mono)
--force-encoder NAME    chafa | img2sixel | magick | kitty
--post-exec CMD         Run CMD after each successful wallpaper apply
--no-post-exec          Disable the saved post-exec hook
--select-only           Browse and select without applying wallpaper
--select-result PATH    Write the selected absolute path to PATH
-h, --help              Show help
-v, --version           Print version and check latest release
--resume                Start at last saved selection
--restore               Reapply saved wallpapers and exit
--start-at N            Start at selection index N (1-based)
```

## Examples

```bash
awtwall
awtwall --dir ~/Pictures/wallpapers
awtwall --backend hyprpaper
awtwall --backend mpvpaper --type mp4
awtwall --type images
awtwall --resume
awtwall --start-at 25
awtwall --force-encoder img2sixel
awtwall --no-sixel
awtwall --alt-screen
awtwall --restore
awtwall --random
awtwall --random-current
awtwall --random-all
awtwall --random-all-different
awtwall --random --no-mpvpaper
awtwall --post-exec 'notify-send "Wallpaper changed" "$AWTWALL_FILE"'
awtwall --select-only --type images
awtwall --select-only --type images --select-result /tmp/awtwall-selection
```

## Selection-only mode

`--select-only` turns awtwall into a pure picker for external consumers. Selecting an image returns the chosen local path without applying it as the desktop wallpaper or mutating normal wallpaper/backend state.

Use `--select-result PATH` when another application needs a machine-consumable result file.

Mouse click, `Space`, or `Enter` accepts the current item. `Escape`, `q`, or `Q` cancels without returning a selection.

## Noninteractive wallpaper API

Requires `jq` for JSON. These standalone modes must be the first argument and do not open the picker, change its preferences, run post-apply hooks, or scan wallpaper directories.

```bash
awtwall --wallpaper-state
awtwall --apply-wallpaper "/home/user/Pictures/wallpapers/forest.png" --output DP-1
awtwall --apply-wallpaper "/home/user/Pictures/wallpapers/loop.mp4" --output DP-3 --backend mpvpaper
```

- `--wallpaper-directory`: returns `{schema: 1, source: "awtwall-config", path: "..."}` for the effective wallpaper directory, including the default when no valid custom directory is saved. Does not create the directory, scan wallpapers or require a compositor.
- `--wallpaper-state`: returns one JSON object with `schema: 1`, `source: "awtwall-saved"`, and `outputs` sorted by output name. Each entry has `output`, `path`, `backend`, and boolean `connected`. Active outputs without saved selections have null path/backend. Disconnected saved selections are included. This is Awtwall's last recorded selection, not a live framebuffer or third-party wallpaper query. Unknown state must not be treated as a restorable wallpaper.
- `--apply-wallpaper PATH --output NAME [--backend NAME]`: accepts one absolute, readable local file and one exact connected output. No all-display target, wildcard, tabs, or line breaks. Backend names are `swww` (including the `awww` alias), `hyprpaper`, and `mpvpaper`. Without an explicit backend, reuse a compatible saved backend when available in the current compositor; MP4 uses mpvpaper, GIF uses swww, and still images otherwise use the saved picker preference or available still backend.
- Success exits zero with one JSON object containing `schema: 1`, `ok: true`, `output`, `path`, and the actual normalized `backend`. Failure exits nonzero with diagnostics on stderr and no success JSON. The API waits for swww's command result, checks hyprpaper's acknowledgment, and checks mpvpaper process startup; these are backend acknowledgments, not visual verification.
- To protect other outputs, the API refuses unsafe global daemon transitions, starting still-image daemons on multiple displays, and ambiguous or untracked mpvpaper processes. Use the normal picker to establish the desired backend first. hyprpaper paths containing commas are rejected. Failed backend application attempts recovery of the recorded previous selection when possible; failure does not commit a new saved selection. Recovery is best effort, not a guarantee of visual restoration.
- Serialize wallpaper mutations (including the picker and restore commands); a snapshot is not a transaction across multiple calls. For Undo, capture the connected output's non-null path and backend before applying, then invoke the exact same API with those values. Do not read or write private state files.

## Icon styles

Awtwall automatically uses Nerd Font icons when Fontconfig detects an installed Nerd Font, otherwise it uses Unicode. For consistent one-cell icons, configure your terminal to use a [Nerd Font Mono](https://www.nerdfonts.com/font-downloads) font. Font detection cannot determine the active terminal font; use `--icons unicode` or `--icons nerd` to override it, or set `WALLPICKER_ICONS` to `unicode`, `nerd`, or `auto`. Awtwall never installs fonts.

## Preview backends

awtwall supports:

- `kitty`
- `img2sixel`
- `chafa`
- `magick` with SIXEL support
- Preview-disabled mode with `--no-sixel`

## Wallpaper backends

### `awww` / `swww`

Best for still-image and GIF wallpapers with transition support. awtwall prioritizes `awww` when both are available.

### `hyprpaper`

Still-image backend for Hyprland. If `awww` / `swww` is unavailable, awtwall can fall back to `hyprpaper` for still images.

### `mpvpaper`

Used for `.mp4` video wallpapers. If `mpvpaper` is selected for a still image, awtwall falls back to an available still-image backend.

## Controls

### Wallpaper browser

- Arrow keys or `h`, `j`, `k`, `l` to move; directional movement wraps between the first and last wallpaper
- Header and footer controls are directly clickable; `?` opens the full command list when needed (`More` appears in narrow terminals)
- Bold keys show the keyboard shortcuts; click anywhere on a key, icon or label to run its action
- Thumbnail labels show the filename and its media format on one row; vertical spacing adapts to terminal height
- `Home` / `End` jump to the first / last wallpaper; `Page Up` / `Page Down` move six items
- Mouse wheel to scroll
- `Space` or `Enter` to apply the selected wallpaper
- Mouse click to select and apply a wallpaper
- `r` to apply a random wallpaper
- `f` to search
- `c` to clear the active search
- `R` to refresh and rescan wallpapers
- `D` to change the wallpaper directory
- `n` to toggle recursive scanning
- `o` to open the wallpaper directory
- `x` to clear the preview cache after confirmation (`y`/`n` or click Yes/No); previews regenerate as you browse
- `E` to configure the post-apply command hook
- `v` or `V` to view version information
- `q`, `Q`, or `Ctrl+C` to quit

In selection-only mode, `Space`, `Enter`, or mouse click accepts the current item instead of applying it.

### Setting menus

- `b` selects the wallpaper backend
- `e` selects the media filter
- `m` or `M` selects the display target and shows the live monitor layout
- `z` selects the `awww` / `swww` resize mode
- `t` selects the transition type
- `d` selects the transition duration
- `p` selects the transition FPS
- `i` selects the interpolation filter
- `P` selects the `hyprpaper` mode

Inside a setting menu:

- Arrow keys or `h`, `j`, `k`, `l` move the selection and wrap at the ends
- Number keys select options 1–10 directly (`0` selects option 10)
- `Enter`, `Space`, or mouse click confirms; the menu footer buttons also support mouse navigation and Back
- Pressing the same setting key again closes its menu
- `b`, `B`, `Escape`, `q`, or `Q` cancels and returns

Text-entry prompts (Find, Folder and Hook) accept letters literally; they are not option menus.

Backend/display controls are intentionally unavailable in selection-only mode.

## Display selector

The display selector scales the compositor's live logical output layout proportionally to the terminal size and shows a numbered list with connector names, resolutions, refresh rates, layout coordinates, and focus. The diagram uses terminal character dimensions (`WALLPICKER_CHAR_PX_W` and `WALLPICKER_CHAR_PX_H`) to preserve aspect ratios. It falls back to the list when the layout cannot be drawn clearly or outputs overlap. Logical layout is not a measurement of physical monitor size.

awtwall reads live compositor state only. Umbriel uses `umbriel outputs --json` for enabled monitors, current modes, logical layout, and focused-output detection. It does not modify compositor monitor configuration files.

## Defaults

- Wallpaper directory: `~/Pictures/wallpapers`
- Recursive scanning: enabled
- Default backend: `swww`
- Default display target: `All displays`

## State and cache

awtwall stores data in:

```text
~/.config/awtwall/
~/.cache/awtwall/
```

This includes saved UI state, per-output wallpaper/backend state, thumbnail and preview cache, and debug logs.

Selection-only mode does not persist normal wallpaper application state.
