# Noctalia Gamemode

A small [Noctalia](https://noctalia.dev/) plugin that adds a **Gamemode** tile to
**Control Center → Home**. One click enables Hyprland tearing for fullscreen apps,
the next click disables it.

Repository: https://github.com/h4ze404/tearing_noctalia

## Repository layout

This is a Noctalia **plugin source repository**. Each plugin lives in its own
subdirectory matching the part of its ID after `/`, so `h4ze404/gamemode` lives in
[`gamemode/`](gamemode/).

```text
.
├── catalog.toml          # catalog for the plugin store / compatibility checks
├── LICENSE               # MIT
└── gamemode/
    ├── plugin.toml       # manifest
    ├── shortcut.luau     # control-center tile logic
    └── README.md         # plugin page shown in the store
```

## Requirements

- Noctalia v5.x with plugin API **24 or newer** (tested on v5.6.0)
- Hyprland **0.57+** using a Lua config (the plugin uses `hyprctl eval`, not
  `hyprctl keyword`)
- `hyprctl` available in `PATH`

## Install from this repo

```sh
noctalia msg plugins source add tearing-noctalia git https://github.com/h4ze404/tearing_noctalia.git
noctalia msg plugins enable h4ze404/gamemode
```

Then add the tile to Control Center Home in `~/.config/noctalia/config.toml`:

```toml
[[control_center.shortcuts]]
type = "h4ze404/gamemode:toggle"
```

Reload the config:

```sh
noctalia msg config-reload
```

You can also do all of this from the GUI: **Settings → Plugins → Add source**,
enable the plugin, then **Settings → Control Center** to add the shortcut.

## Updating

```sh
noctalia msg plugins update tearing-noctalia
```

## Local development

```sh
noctalia msg plugins source add my-dev path ~/dev/noctalia-gamemode
noctalia msg plugins enable h4ze404/gamemode
```

`.luau` edits hot-reload automatically; manifest changes need a config reload.

## Uninstall

```sh
noctalia msg plugins disable h4ze404/gamemode
noctalia msg plugins source remove tearing-noctalia
```

Remove the `[[control_center.shortcuts]]` entry with
`type = "h4ze404/gamemode:toggle"` from your config if you no longer want the tile.

## License

MIT — see [LICENSE](LICENSE).
