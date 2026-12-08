# Light/dark toggle

**Intent:** one key flips the whole desktop between `rose-pine` and
`rose-pine-dawn`, including open foot windows, GTK apps and browsers.

**Non-goals:** sunset scheduling; remembering the last dark theme; touching
nvim config (it already follows the terminal background, in Rosé Pine colours).

**Constraints:** switching stays rebuild-free; `hms` must not reset the chosen
mode; everything stays behind `isDesktop`.

## Approaches

- **Extend `theme-set` (picked):** menu, terminal and keybind share one path.
- Separate toggle script: themes picked from the menu would not update GTK.
- darkman: a daemon whose main benefit is scheduling, which is a non-goal.

## Design

- `palette.nix` gains optional `light = true` (dawn only). `mkTheme.nix` writes
  a `scheme` file containing `light` or `dark`.
- Each `foot.ini` carries `[colors-dark]` and `[colors-light]`: its own palette
  in its own slot, and `rose-pine` / `rose-pine-dawn` in the other.
  `initial-color-theme` matches the scheme. SIGUSR1/SIGUSR2 switch open windows.
- `theme-set` sets `color-scheme`, `gtk-theme` and `icon-theme` via `gsettings`
  and signals foot. `theme-set toggle`: dark goes to dawn, light to `rose-pine`.
- `home.nix` stops managing those three keys and the prefer-dark flags.
- `SUPER + CTRL + T` runs `theme-set toggle`.

## Known limits

- home-manager resets the keys it stops managing, so run `theme-set` once per
  machine after the first `hms`.
- foot windows opened before the change need reopening.
- Switching between two dark themes still only affects new foot windows.
