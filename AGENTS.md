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
- opencode builds against nixpkgs' stock bun (1.4.x) — the old crash from the
  bun code-splitting regression is fixed upstream via the derivation's
  `splitting: false` patch. Don't reintroduce a bun pin for it.

## Hybrid config model

- **Live symlinked config** (edit in repo → takes effect immediately, no switch):
  `dot-config/{nvim,yazi,opencode}` and `dot-config/Code/User/settings.json`
  (both OSes; VS Code's path differs on macOS),
  `dot-config/{foot,hypr,waybar,mako,fuzzel,swayosd}` (Linux),
  `dot-config/ghostty` (macOS), `dot-config/swaylock/swaylock.base`,
  `dot-local/bin/*` (`~/.local/bin`), and `dot-zshrc` (sourced by the generated
  `~/.zshrc`); all via `xdg.configFile."name".source = link` / `home.file`.
- `dot-config/opencode/` **is the live OpenCode config itself** (`~/.config/opencode`),
  linked on both OSes: `opencode.jsonc` enables the `ponytail` plugin and its
  nested `AGENTS.md` carries the global rules. Its `.gitignore` keeps
  `node_modules/` and `package*.json` untracked — that is intentional.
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
  config with `lib.mkIf pkgs.stdenv.hostPlatform.isLinux` (systemd services,
  Linux-only `~/.local/bin` links) or `isDarwin` (launchd). Unguarded platform
  config breaks the other OS.
- `isDesktop = isLinux && getEnv "DOTFILES_HEADLESS" == ""` gates the whole
  Hyprland stack. A headless host (`DOTFILES_HEADLESS=1` in its untracked
  `~/.zshenv`) also drops the font packages + `fontconfig`, the yazi preview
  deps (image/video), and `targets.genericLinux`'s desktop-entry wiring.
- Never add `user.name`/`email` to home.nix — git identity comes from each
  account's untracked `~/.config/git/config.local`.

## Hyprland specifics (Linux)

- Config is **Lua**: `dot-config/hypr/hyprland.lua` + `modules/*.lua` (not
  hyprland.conf). Reload live with `hyprctl reload`.
- `dot-config/hypr/hypridle.conf` is the one **hyprlang** file (hypridle is a
  separate daemon) — edit it as `.conf`, not Lua.
- **swaylock trap**: only `swaylock.base` is linked into the store-less repo;
  `~/.config/swaylock/config` is *generated* by `theme-set` (base + theme). Edit
  the base, never the generated file.
- **Themes**: source of truth is `dot-config/themes/<name>/palette.nix` (14
  slots + optional `foot` overrides, `light = true` and `wallpaper`). Nix renders the
  consumer files at `hms`; `theme-set` repoints `~/.config/theme/current` with
  no rebuild. Colour tweaks need `hms`; switching does not. Open
  foot windows follow light/dark; dark-to-dark switches only affect new ones.
  `theme-set` owns the GTK `gsettings` keys, so keep `gtk.theme`, `iconTheme`
  and `colorScheme` out of `home.nix`.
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

## Git conventions

- Commit messages: `scope: description`, imperative, lowercase — e.g. `hypr: add shutdown`.
- Commits are small and focused; scope is the touched area (hypr, opencode, fonts, theme, docs, repo).
- Commit directly to `main`; no feature branches.