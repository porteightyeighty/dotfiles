# Theming refactor plan — one palette, generated at build time

## Goal

Replace the hand-synced matrix of 7–8 per-theme files with a single source of
truth per theme, rendered by Nix at build time, so adding a theme is one palette
block and the hardcoded palette copies disappear.

Authoring a theme requires `hms`; **switching** a theme stays rebuild-free
(symlink repoint plus daemon reload).

## Current state

- `theme-set` (`dot-local/bin/theme-set`) repoints `~/.config/theme/current` and
  performs ad-hoc reloads. The mechanism is sound; the content layer is not.
- Each `dot-config/themes/<name>/` holds `palette.css`, `palette.lua`,
  `mako.conf`, `fuzzel.conf`, `foot.ini`, `swaylock.conf`, `btop.theme`,
  `background` — the same 14 colours restated by hand (~100 colour lines per
  theme, ~400 total).
- Two more hardcoded copies of the palette exist in code:
  `hypr/modules/looknfeel.lua:15` and `hypr/modules/autostart.lua:37`.
- `README.md:88` claims a `~/Pictures/Wallpapers/current` that nothing reads.

## Findings — what is derivable from the 14 slots

Slots (`palette.lua`): `bg bg_alt bg_over fg fg_dim fg_muted accent accent_alt
ok warn error line rose pine`.

| Output | Mapping | Derivable? |
|---|---|---|
| `palette.css` / `palette.lua` | identity | yes |
| `background` | `bg` | yes |
| `mako.conf` | `bg`+`ee`, `fg`, `accent`; low=`fg_muted`, crit=`error` | yes |
| `fuzzel.conf` | `bg`+`f2`, `fg`, `accent`; selection=`bg_over` | yes |
| `swaylock.conf` | `bg`, `accent`, `accent_alt`, `error`, `warn`; inside=`bg`+`cc` | yes |
| `btop.theme` | fixed slot map (see below) | yes |
| `foot.ini` | regular1..3=`error`/`ok`/`warn`; regular7=`fg_dim`; bright0=`fg_muted`; bright7=`fg` | **partly** |

`btop.theme` map (verified against all four themes):

```
main_bg=bg            main_fg=fg          title=fg            hi_fg=accent
selected_bg=bg_over   selected_fg=fg      inactive_fg=fg_muted
proc_misc=accent_alt  cpu_box/mem_box/net_box/proc_box/div_line=line
temp_start=ok         temp_mid=warn       temp_end=error
cpu_start=accent_alt  cpu_mid=accent      cpu_end=error
free_start=bg_over    free_mid=ok         free_end=ok
cached_start=bg_over  cached_mid=accent_alt  cached_end=accent
available_start=bg_over  available_mid=warn  available_end=warn
used_start=bg_over    used_mid=rose       used_end=error
download_start=bg_over  download_mid=ok   download_end=accent_alt
upload_start=bg_over  upload_mid=rose     upload_end=error
```

### The one real exception: foot ANSI 4/5/6

"Blue/magenta/cyan" cannot be derived from fixed slots because the palette's
slot names are assigned differently per theme:

- rose-pine: `pine`=blue, `accent`=magenta, `accent_alt`=cyan
- tokyo-night: `accent`=blue, `accent_alt`=magenta, `pine`=cyan

`rose-pine-dawn` additionally sets `regular0=fg` (light-theme special case).

Resolve with an optional per-theme `foot` override block in the palette:

```nix
foot = {
  regular0 = "fg";          # dawn
  ansi4 = "pine"; ansi5 = "accent"; ansi6 = "accent_alt";   # defaults
  # tokyo-night overrides: ansi4 = "accent"; ansi5 = "accent_alt"; ansi6 = "pine";
};
```

## Design (chosen: build-time generation)

### Source of truth

Palettes live in Nix, one block per theme. Preferred layout keeps a per-theme
directory so wallpapers stay adjacent:

```
dot-config/themes/<name>/
  palette.nix     # the 14 slots + optional foot overrides
  wallpaper       # optional binary; omitted themes fall back to `background`
```

`palettes.nix` (or a `themes.nix`) imports each `palette.nix`, applies defaults,
and exposes the theme set. Adding a theme = create the directory + add one entry.

### Generation

A Nix function renders each theme into a store directory. Sketch:

```nix
{ pkgs, lib, ... }:
let
  hex = c: lib.removePrefix "#" c;

  mkTheme = name: p:
    pkgs.runCommand "theme-${name}" { } ''
      mkdir -p $out
      # palette.css / palette.lua / background / mako.conf / fuzzel.conf /
      # swaylock.conf / btop.theme / foot.ini, each built from `p` and the
      # documented maps above.
      ${lib.optionalString (p ? wallpaper) ''
        cp ${p.wallpaper} $out/wallpaper
      ''}
    '';

  themes = lib.mapAttrs mkTheme (import ./palettes.nix);
in
themes
```

No interpreter at build or runtime; every value is a plain string transformation.
Validation is implicit: a missing slot referenced by a mapping fails eval.

### Wiring into home-manager

- Link each generated dir: `xdg.configFile."themes/<name>".source = themes.<name>`
  (store symlink — replaces today's single out-of-store `dot-config/themes` link
  at `home.nix:439`).
- `home.file.".local/bin/theme-set"` link is unchanged (`home.nix:400`).
- Bootstrap activation (`home.nix:387`) is unchanged.
- Platform gate can be relaxed for the parts that make sense on macOS (see
  Portability).

### Runtime: `theme-set`

Mostly unchanged:

1. Glob `~/.config/themes/*/` (still works; entries are now store symlinks).
2. Repoint `~/.config/theme/current`.
3. Concat `swaylock.base` + generated `swaylock.conf`; point btop at the
   generated `btop.theme`.
4. Per-daemon reload block as today.

`theme-gen` is not needed — generation happened during `hms`.

## Portability implications

Because palette + mappings are platform-agnostic, this is the first design that
can theme macOS from the same source:

- Generate a ghostty config from the palette and link it on `isDarwin`, instead
  of the hardcoded `theme = Dracula+` in `dot-config/ghostty/config.ghostty:8`.
- Keep Linux-only consumers (waybar, mako, swayosd, swaylock, hypr, btop) gated
  exactly as they are.

This is an optional follow-up, not required for the Linux refactor.

## Cleanups to fold in

- `looknfeel.lua`: keep the absent-file fallback, but read a generated
  `palette.fallback.lua` rather than inline hexes at line 15.
- `autostart.lua:37`: drop the hardcoded `#191724`; read `background` only.
- `README.md:88`: correct the wallpaper claim to `themes/<name>/wallpaper`, else
  `background`.
- `README.md:108`: reword "Nothing is generated at build time" to "Generated at
  build time, selected at runtime; switching needs no rebuild."
- `docs/hyprland-backlog.md:44-64`: update the Theming section — the "adding a
  theme means writing six files by hand" note no longer applies, and GTK remains
  the documented exception.

## Migration steps

1. Add the palette sources (`palette.nix` per theme) with values copied from the
   existing `palette.lua` files.
2. Implement `mkTheme`; render all four themes and **diff against the committed
   files** — output must match byte-for-byte except documented header comments.
3. Add the `foot` override blocks where derivation is wrong (ANSI 4/5/6 mapping
   for tokyo-night; `regular0="fg"` for rose-pine-dawn).
4. Delete the hand-written generated files from the repo, leaving only
   `palette.nix` (+ optional `wallpaper`).
5. Rewire `home.nix` theme links; update `theme-set` if the glob needs adjusting.
6. Verify: `hms`; then `theme-set` each theme; `hyprctl configerrors`; eyeball
   waybar / mako / fuzzel / foot (new window) / swayosd / swaylock / btop; confirm
   a theme with only `palette.nix` produces every output.

## Risks / edge cases

- **GTK `@import` resolution.** waybar/swayosd import `../theme/current/palette.css`
  relative to their symlink location in `~/.config`. `theme/current` will point
  at a store dir; verify GTK still resolves the relative import (it does today,
  and store symlinks are followed the same way).
- **Authoring loop.** Colour tweaks now need `hms`; there is no live
  edit-and-`theme-set` path. Acceptable per the chosen tradeoff, but note it.
- **Wallpaper binaries.** They stay repo assets and are copied into the store by
  the generator; `lib.optionalAttrs (p ? wallpaper)` keeps absence clean.
- **Fresh-machine ordering.** `theme-set` bootstrap still runs during
  `linkGeneration`; generated store dirs already exist by then, so no change.

## Out of scope (deliberate)

- GTK apps (`gtk.*` in `home.nix:349`) stay pinned to `adw-gtk3-dark`; runtime
  `gsettings` writes would be reverted by the next `hms`. `rose-pine-dawn`
  consequently keeps dark file dialogs.
- nvim keeps its own rose-pine plugin + `<leader>tt` toggle.
- Cursor/icon theming.

## Open questions

1. Palette source location: per-theme `palette.nix` (recommended, keeps wallpapers
   adjacent) vs one central `themes.nix`?
2. Fold in the macOS/ghostty generation now, or leave it as a follow-up?
3. Fold in the hardcoded-copy / README cleanups in the same change, or
   separately? (Recommended: same change — they are small.)
