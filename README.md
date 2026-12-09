# awtwall

awtwall is a fast TUI wallpaper picker for Wayland with image previews, saved settings, live monitor layouts, and keyboard-first controls.

It supports still images, GIFs, and MP4 wallpapers through `awww` / `swww`, `hyprpaper`, or `mpvpaper`.

<img src="./awtwall_preview.gif" alt="awtwall wallpaper picker preview" width="700">

## Features

- Keyboard-first browsing, search, media filters, and image previews.
- Live display layouts for Hyprland, Sway, niri, and Umbriel.
- Still images, GIFs, and video wallpapers; per-display state and restore.
- Random wallpapers, optional post-apply hooks, and selection-only mode.

## Documentation

- [INSTALL.md](INSTALL.md) for AUR and manual installation
- [UPDATE.md](UPDATE.md) for AUR and manual updates
- [UNINSTALL.md](UNINSTALL.md) for AUR and manual removal
- [USAGE.md](USAGE.md) for flags, examples, keybinds, backends, defaults, and saved state

## Usage

```bash
awtwall [options]
```

Restore the last applied wallpaper state without opening the UI:

```bash
awtwall --restore
```

## Version

```bash
awtwall -v
awtwall --version
```

For upgrade instructions, see [UPDATE.md](UPDATE.md).

## Development checks

Run the same portable regression checks used by active CI from a repository clone on Linux. Requires Bash, Git, jq and standard Linux command-line utilities.

```bash
bash tests/validate.sh
```

These checks do not require a live Wayland session or wallpaper backend. They do not replace hardware/runtime testing. Public source retains the test suite; CI orchestration is maintained separately.

## License

This project is licensed under the [MIT License](LICENSE).

### Legal Notice

This project is a general-purpose open-source utility that runs locally. It does not provide a hosted service and does not collect user data. Users are responsible for complying with laws and regulations in their own jurisdiction when using this software.

## Donate

Built and maintained out of passion. Always FOSS. Donations appreciated.  
[Donate via PayPal](https://www.paypal.com/donate/?business=XSNV4QP8JFY9Y&no_recurring=0&item_name=Built+and+maintained+out+of+passion.+Always+FOSS.+Donations+appreciated.+%28smtty%2C+MicLockTray%2C+awtarchy%29&currency_code=USD)
