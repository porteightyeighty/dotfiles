# AGENTS.md

Home-manager + Nix flake dotfiles, portable across macOS and Linux. No app code,
no tests, no CI — verification is running the switch.

## Switching

- Rebuild/activate after editing `flake.nix` / `home.nix`:
  `home-manager switch --flake ~/dotfiles#default --impure` (alias `hms`).
  **`--impure` is mandatory**: the config reads `$USER`, `$HOME`, and
  `builtins.currentSystem` at eval time; pure evaluation silently builds for the
  wrong user/machine. Never "fix" this. The `-b backup` flag renames collisions.
- `home.nix` deliberately sets `manual.manpages.enable = false` and
  `news.display = "silent"` — not bugs, leave them.

## Hybrid config model

- **Live symlinked config** (edit in repo → takes effect immediately, no switch):
  `dot-config/{nvim,foot,ghostty,yazi,hypr,waybar,mako,fuzzel,swayosd}` and
  `dot-config/swaylock/swaylock.base` (via `xdg.configFile."name".source = link`),
  `dot-local/bin/*` (`~/.local/bin`), and `dot-zshrc` (sourced by the generated
  `~/.zshrc`). The terminal config is platform-gated: `foot` is linked on Linux,
  `ghostty` on macOS (see `xdg.configFile` in `home.nix`).
- **Gating off a link leaves a stale symlink**: home-manager only cleans dead
  links, and an out-of-store link still resolves through the old generation, so
  `~/.config/foo` survives a switch after you drop its `home.nix` entry. `rm` it
  by hand (seen when ghostty moved to Darwin-only).
- **Declared via home-manager modules** (edit → needs switch): git, tmux,
  starship, zsh, packages, gtk, xdg.portal, activation blocks, generated themes.
- **Adding a new symlinked config is two steps**: create `dot-config/foo/` or
  `dot-local/...` AND register a `link` entry in `home.nix`, then switch.
  (`link = config.lib.file.mkOutOfStoreSymlink`.) Files under an already-linked
  directory need no home.nix change. Top-level `dot-*` files map to `~/.X`
  (`dot-npmrc`, `dot-gitignore_global`) and must be registered the same way.

## Portability

- The flake must build for any account on either OS. Gate all platform-specific
  config with `lib.mkIf pkgs.stdenv.hostPlatform.isLinux` (Hyprland stack, gtk,
  portals, sway* configs, systemd services, Linux-only `~/.local/bin` links) or
  `isDarwin` (launchd). Unguarded platform config breaks the other OS.
- Never add `user.name`/`email` to home.nix — git identity comes from each
  account's untracked `~/.config/git/config.local`.

## Hyprland specifics (Linux)

- Config is **Lua**: `dot-config/hypr/hyprland.lua` + `modules/*.lua` (not
  hyprland.conf). Reload live with `hyprctl reload`.
- **swaylock trap**: only `swaylock.base` is linked into the store-less repo;
  `~/.config/swaylock/config` is *generated* by `theme-set` (base + theme). Edit
  the base, never the generated file.
- **Themes**: source of truth is `dot-config/themes/<name>/palette.nix` (14
  slots + optional `foot` overrides + optional `wallpaper`). Nix renders the
  consumer files at `hms`; `theme-set` repoints `~/.config/theme/current` with
  no rebuild. Colour tweaks need `hms`; switching does not. foot reads its
  colours only at startup, so a switch affects new windows.
- **swaylock and mate-polkit come from dnf, not nix** (`scripts/fedora-bootstrap.sh`):
  a setuid PAM helper cannot exist in the store, so a nix-built locker rejects
  every correct password. Don't move them into `home.packages`.

## New Fedora machine order

1. `home-manager switch --flake ~/dotfiles#default --impure` (also generates the
   GPU-setup script)
2. `./scripts/fedora-bootstrap.sh` (sudo; system pkgs + GDM session entry)

## Misc

- nvim LSPs/formatters are Mason-managed, not nix; `nvim min|std FILE` picks a
  lighter profile via the zsh wrapper.
- `home.nix` inline comments record hard-won edge cases (SELinux login shells,
  CA bundle for MITM proxies, out-of-store symlinks) — preserve when editing.