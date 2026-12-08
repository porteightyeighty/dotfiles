# Light/Dark Toggle Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `SUPER + CTRL + T` flips the whole desktop between `rose-pine` and `rose-pine-dawn`, including open foot windows and GTK apps.

**Architecture:** Nix renders a `scheme` file and a two-palette `foot.ini` per theme. `theme-set` reads `scheme`, writes the GTK `gsettings` keys and signals foot. `home.nix` stops managing those keys so `hms` cannot revert them.

**Tech Stack:** Nix/home-manager, bash, Hyprland Lua config, foot 1.28.

**Spec:** `docs/superpowers/specs/2026-12-08-light-dark-toggle-design.md`

## Global Constraints

- `hms` means `home-manager switch --flake ~/dotfiles#default --impure -b backup`.
- Everything stays behind `isDesktop`. Switching themes needs no rebuild.
- Do not touch or stage `dot-config/nvim`: it holds unrelated uncommitted work.
- Commit to `main`, staging only the files each task names. Subject line only, no trailers.
- The repo has no test suite; each task is verified by the commands it lists.

## Review Focus

- `hms` while in light mode: stays light (Task 3).
- Two quick presses: both apply, and only one `swaybg` is left running (Task 2).
- `theme-set` run during home-manager activation, without `gsettings`, `pkill` or a session bus: still finishes (Task 2).
- Toggling from `tokyo-night`, whose `foot.ini` is not in the pair: foot goes to dawn (Task 2).
- nvim inside tmux: follows the toggle, or is recorded as a limit (Task 3).

---

### Task 1: Render scheme and two-palette foot.ini

**Files:**
- Modify: `dot-config/themes/rose-pine-dawn/palette.nix`, `dot-config/themes/mkTheme.nix`, `dot-config/foot/foot.ini` (header comment)

**Interfaces:**
- Produces: `~/.config/themes/<name>/scheme`, containing `light` or `dark` and a newline. `foot.ini` has both `[colors-dark]` and `[colors-light]`.

- [ ] **Step 1:** Add `light = true;` to dawn's `palette.nix`.
- [ ] **Step 2:** In `mkTheme.nix`, set `scheme = if p.light or false then "light" else "dark"` and add `"scheme" = "${scheme}\n"` to `files`.
- [ ] **Step 3:** Turn the body of `footIni` into `footColors = section: p: ...`, which emits one `[section]` block. The `foot` defaults, `h` and `hf` must resolve against its `p` argument, not the outer theme.
- [ ] **Step 4:** Build `footIni` in this order: a header comment, `initial-color-theme=${scheme}`, the `colors-dark` block, the `colors-light` block. The theme's own palette fills its own slot. The other slot uses `import ./rose-pine/palette.nix` (dark) or `import ./rose-pine-dawn/palette.nix` (light). Replace `footHeader` and `lightRegular0` with one header; their "just a slot" comment is no longer true.
- [ ] **Step 5:** Update the `foot.ini` header comment: light/dark switches reach open windows; a switch between two dark themes only reaches new ones.
- [ ] **Step 6: Verify.** Run `hms`, then:

```bash
grep . ~/.config/themes/*/scheme
grep -A1 -E '^(initial|\[colors)' ~/.config/themes/{rose-pine,rose-pine-dawn,tokyo-night}/foot.ini
foot --check-config; echo $?
```

Expected: only dawn is `light`. Dark background is `191724` for rose-pine and dawn, and tokyo-night's own `bg` for tokyo-night. Light background is `faf4ed` in all three. Exit code 0.

- [ ] **Step 7: Commit** the three files: `theme: render light and dark foot palettes`

### Task 2: theme-set applies the scheme and toggles

**Files:**
- Modify: `dot-local/bin/theme-set`

**Interfaces:**
- Consumes: `scheme` and `foot.ini` from Task 1.
- Produces: `theme-set toggle`.

- [ ] **Step 1:** Add `scheme` to the required-files loop.
- [ ] **Step 2:** Before `THEME="$1"`, handle `toggle`. The target is `rose-pine` if `$CURRENT/scheme` reads `light`, otherwise `rose-pine-dawn` (also when the file is missing). Then:

```bash
# -o: the swaybg this spawns must not inherit the lock.
exec flock -o "${XDG_RUNTIME_DIR:-/tmp}/theme-set.lock" "$0" "$target"
```

Only `toggle` takes the lock, because `flock` may not be on the activation PATH.

- [ ] **Step 3:** At the top of `reload()`, apply the scheme. Every command ends in `2>/dev/null || true`.

| scheme | `color-scheme` | `gtk-theme` | `icon-theme` | foot |
|---|---|---|---|---|
| dark | `prefer-dark` | `adw-gtk3-dark` | `Papirus-Dark` | `pkill -USR1 -u "$(id -u)" -x foot` |
| light | `prefer-light` | `adw-gtk3` | `Papirus-Light` | `pkill -USR2 -u "$(id -u)" -x foot` |

The keys are in the `org.gnome.desktop.interface` schema.

- [ ] **Step 4: Verify.** Close foot windows opened before Task 1, open a new one, and run:

```bash
theme-set rose-pine; theme-set toggle
gsettings get org.gnome.desktop.interface color-scheme   # 'prefer-light'; this window turns light
theme-set tokyo-night; theme-set toggle                  # "theme: rose-pine-dawn", window light
theme-set toggle & theme-set toggle & wait; sleep 1
pidof swaybg | wc -w                                     # 1
theme-set rose-pine
```

Then check it survives a missing `gsettings`, `pkill` and session bus:

```bash
d=$(mktemp -d); for c in bash env cat ln mkdir basename readlink grep sed touch id sleep; do ln -s "$(command -v $c)" "$d/$c"; done
env -i HOME="$HOME" PATH="$d" "$d/bash" ~/.local/bin/theme-set rose-pine; echo $?   # "theme: rose-pine", then 0
rm -r "$d"
```

- [ ] **Step 5: Commit** `theme-set`: `theme: switch gtk and open terminals, add toggle`

### Task 3: Hand GTK to theme-set, bind the key, update docs

**Files:**
- Modify: `home.nix` (package list at line 81, `gtk` block at 372-397), `dot-config/hypr/modules/bindings.lua`, `README.md` (Theming), `AGENTS.md` (Themes), `docs/hyprland-backlog.md:53-60`

**Interfaces:**
- Consumes: `theme-set toggle` from Task 2.

- [ ] **Step 1:** In the `gtk` block, remove `colorScheme`, `theme`, `iconTheme` and the three `extraConfig` lines. Keep `enable`, `cursorTheme` and `gtk4.theme`, renaming the last to `adw-gtk3` (its GTK4 CSS is identical in both variants and follows `prefers-color-scheme`). Keep the Tokyo Night comment, and note that `theme-set` owns the three keys because home-manager would revert them on every switch.
- [ ] **Step 2:** Add `adw-gtk3` and `papirus-icon-theme` to the `isDesktop` package list.
- [ ] **Step 3:** Bind `mainMod .. " + CTRL + T"` to `hl.dsp.exec_cmd("theme-set toggle")` with description `Toggle light/dark`, following the neighbouring binds.
- [ ] **Step 4:** Docs.
  - README: replace the "pinned to adw-gtk3-dark" paragraph, and add `theme-set toggle`, the keybind and the optional `light = true`. Say to run `theme-set rose-pine` once from inside Hyprland after the first `hms` on a machine.
  - README and backlog: nvim follows light/dark through the terminal background but always uses Rosé Pine colours. `<leader>tt` pins that nvim session until restart.
  - AGENTS.md: add `light` to the palette description and correct the sentence about foot only reading colours at startup.
  - Backlog: drop the "GTK is outside the switch" item.
- [ ] **Step 5: Verify that `hms` keeps the mode.**

```bash
hms && hyprctl reload && hyprctl configerrors            # no errors
grep -E 'dark|color-scheme' ~/.config/gtk-{3,4}.0/settings.ini   # no output
theme-set rose-pine-dawn && hms
gsettings get org.gnome.desktop.interface color-scheme   # 'prefer-light'
```

- [ ] **Step 6: Verify by eye (user).** Open foot, nvim, nvim inside tmux, a GTK3 app, nautilus and a browser on a site that follows the system setting. Press `SUPER + CTRL + T` twice. Everything should follow both ways. If nvim inside tmux does not, add that to the README as a limit; do not edit nvim or tmux config.
- [ ] **Step 7: Commit** the five files plus `docs/superpowers`: `theme: add light/dark toggle keybind`
