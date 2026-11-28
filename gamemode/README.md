# Gamemode

Adds a **Gamemode** tile to Noctalia's Control Center → Home tab. It toggles
Hyprland tearing for fullscreen applications.

## What it changes

When enabled:

```lua
hl.config({ general = { allow_tearing = true } })
```

and a named window rule is enabled:

```lua
hl.window_rule({
  name    = "noctalia gamemode tearing",
  match   = { class = ".*", fullscreen = true },
  immediate = true,
})
```

When disabled, `general.allow_tearing` is set back to `false` and the rule is
disabled again.

**It does not disable or change any Hyprland effects** — animations, shadows,
blur, opacity and everything else stay as they are.

## Usage

- **Left click** — toggle tearing on/off.
- **Right click** — re-read the actual Hyprland state and refresh the tile.

The tile initializes itself from `hyprctl getoption general:allow_tearing`, so
it survives a compositor restart.

## Notes

Hyprland only tears when a window is truly fullscreen and nothing else is
visible on that monitor — no bars, overlays, notifications, lock screens or
other windows. If the Noctalia bar blocks tearing for you, hide it separately
(for example with `noctalia msg bar-hide`); this plugin deliberately does not
touch it.

Because your Hyprland config is Lua-based, the plugin uses `hyprctl eval`.
The classic `hyprctl keyword` command does not work with a Lua config provider.

## Entry

```toml
[[control_center.shortcuts]]
type = "h4ze404/gamemode:toggle"
```
