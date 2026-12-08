# porteightyeighty Dotfiles

A reproducible dev environment (macOS or Linux) driven by a **Nix flake + [home-manager](https://github.com/nix-community/home-manager)**.

It's a **hybrid** setup:

- **Native home-manager modules** for simple/standalone tools (`git`, `tmux`).
- **Symlinked configs** for everything that's edited often (`nvim`, `yazi`,
  `zsh`, and the terminal — `foot` on Linux, `ghostty` on macOS). These are
  out-of-store symlinks back
  into this repo, so edits take effect immediately — no rebuild required.
- CLI tools come from nix (`home.packages`); language runtimes stay on their own
  managers (`nvm`, `rbenv`, `sdkman`); GUI apps stay on Homebrew casks.

The config is **portable across accounts and platforms**: the user, home directory,
and system are all read from the environment at build time (`$USER`, `$HOME`,
`builtins.currentSystem`), so the same flake works for any login on macOS or Linux
without enumerating usernames or architectures. (This is why switches use
`--impure`.) Git identity is kept out of the repo — each account provides its own
untracked `~/.config/git/config.local`.

On a **headless host** there is no desktop to render, so the Hyprland stack
(compositor, bar, notifications, portals, GTK theme) is skipped. Set
`DOTFILES_HEADLESS=1` in that account's untracked `~/.zshenv` before switching;
unset — the default — gives the full desktop.

## Prerequisites

- [Determinate Nix](https://docs.determinate.systems/) (or any Nix with flakes enabled)
- `git`

Everything else is provided by the flake.

## Getting started (new account / machine)

```bash
# 1. Clone into your home folder
git clone <this-repo> ~/dotfiles

# 2. Set your git identity (untracked — never committed)
mkdir -p ~/.config/git
cat > ~/.config/git/config.local <<'EOF'
[user]
	name = Your Name
	email = you@example.com
EOF

# 3. First build + activate (-b backup renames any colliding plain files)
nix run home-manager/master -- switch --flake ~/dotfiles#default --impure -b backup
```

On a headless server (no desktop), set `DOTFILES_HEADLESS=1` in the account's
untracked `~/.zshenv` before this step — see the portability note above.

Open a fresh shell and confirm tools resolve into the nix profile, e.g.
`command -v rg` → `~/.nix-profile/bin/rg`.

## Tools outside nix

Runtimes and self-updating CLIs aren't nix packages. After the switch above:

- **nvm** — auto-installed by the `zsh-nvm` zinit plugin on first shell start; then `nvm install --lts`.
- **sdkman** (Java/Maven only) — `curl -s "https://get.sdkman.io" | bash`.
- **Salesforce CLI (`sf`)** — install per the [official docs](https://developer.salesforce.com/tools/salesforcecli). On macOS:
  ```bash
  curl -fsSL https://developer.salesforce.com/media/salesforce-cli/sf/channels/stable/sf-arm64.pkg -o /tmp/sf.pkg
  sudo installer -pkg /tmp/sf.pkg -target /
  ```
  On Linux use the tarball / `npm i -g @salesforce/cli` route from the same docs.

## Day-to-day

After editing `flake.nix` / `home.nix`, re-activate with the alias:

```bash
hms   # = home-manager switch --flake ~/dotfiles#default --impure
```

Symlinked configs (nvim, yazi, zsh, …) are live — just edit the files in this repo,
no `hms` needed.

## Hyprland (Linux)

Skipped entirely when `DOTFILES_HEADLESS=1` — see the portability note above.

The desktop is Hyprland, config symlinked out-of-store from this repo so edits
in the working tree take effect with `hyprctl reload` — no rebuild.

`dot-config/hypr/hyprland.lua` started as **Hyprland's own shipped default
config** and is now a thin entry point over `dot-config/hypr/modules/` —
`monitors`, `looknfeel`, `input`, `autostart`, `bindings`, `windows`. The stock
file is still a useful reference:
`$(dirname "$(readlink -f "$(command -v Hyprland)")")/../share/hypr/hyprland.lua`.

A bar (waybar), notifications (mako), screenshots (grim + slurp), an idle
ladder (hypridle + swaylock), clipboard history (cliphist, `SUPER+SHIFT+V`), an
OSD for the media keys (swayosd) and a wallpaper (swaybg — drop an image at
`themes/<name>/wallpaper`, otherwise the theme's `background` colour) sit on top. Network
and bluetooth are keyboard-driven rather than tray applets: waybar shows their
status (`network`, `bluetooth`), and `SUPER+CTRL+W` /
`SUPER+CTRL+B` open floating `wifitui` / `bluetui` pickers (clicking the bar
icons does too). For networks with a browser login, `wifi-login` (also "Wi-Fi
Login" in the settings menu) pauses Mullvad, opens the portal in a throwaway
Firefox profile, and restores the VPN when you're through.

### Theming

One palette drives the lot. Authoring a theme is a `palette.nix` under
`dot-config/themes/<name>/` (rendered by Nix at `hms`); the active one is
whatever `~/.config/theme/current` points at.

```bash
theme-set                 # list, marking the active one with *
theme-set rose-pine-moon  # switch
theme-set toggle          # rose-pine-dawn <-> rose-pine, also SUPER+CTRL+T
```

Shipped: `rose-pine` (default), `rose-pine-moon`, `rose-pine-dawn` (light) and
`tokyo-night`. The Rosé Pine values come from the upstream `rose-pine/palette`
repo rather than being eyeballed.

Generated at build time, selected at runtime; switching needs no rebuild:

| Consumer | Reads it via |
|---|---|
| waybar, swayosd | CSS `@import` of `palette.css` |
| mako, fuzzel | `include=` |
| hypr borders | `dofile` of `palette.lua` |
| swaybg | theme's `wallpaper`, else its `background` colour |
| btop | `themes/current.theme` symlink |
| swaylock | **the one exception** — no include directive, so `theme-set` concatenates `swaylock.base` with the theme into `~/.config/swaylock/config`. Edit the base, not the generated file. |

`theme-set` also sets the GTK theme, icons and system light/dark preference
through `gsettings`, and flips open foot windows. After the first `hms` on a
machine, run `theme-set rose-pine` once from inside Hyprland to set them.

nvim follows light/dark through the terminal background, always in Rosé Pine
colours; `<leader>tt` pins that session until restart. Ghostty (macOS) keeps
its own theme.

Adding a theme is a `palette.nix` (14 colour slots, optional `foot` overrides,
`light = true` for a light theme)
plus an optional `wallpaper`, then `hms`. `docs/hyprland-backlog.md` records
what was considered and skipped.

**The lock screen is the one piece that cannot come from nix.** PAM's
`pam_unix` verifies passwords through the setuid-root `unix_chkpwd` helper, and
the nix store cannot carry a setuid bit, so a nix-built locker (hyprlock
included) rejects every correct password. `swaylock` therefore comes from `dnf`
via `fedora-bootstrap.sh`. If a locker ever starts refusing a password you know
is right, check which one is on `PATH` — that is this problem resurfacing.

Idle behaviour lives in `dot-config/hypr/hypridle.conf` (hyprlang, not Lua —
hypridle is a separate daemon): dim at 5m, lock at 10m, screen off at 11m,
suspend at 30m, and lock before sleep so closing the lid is safe.
`SUPER+CTRL+L` locks on demand. Everything locks via `loginctl lock-session`,
so the locker is named in exactly one place.

**Lua, not `hyprland.conf`.** As of 0.56 Hyprland looks for `hyprland.lua`
first and only falls back to the legacy hyprlang `.conf` parser. The Lua config
ships LuaLS type definitions at `share/hypr/stubs/hl.meta.lua`, so nvim can
complete and typecheck it.

**Where each piece comes from:**

- **Compositor — nix.** Fedora dropped the package after F42.
- **System layer — `dnf`,** via `scripts/fedora-bootstrap.sh`: a handful of
  packages (including `swaylock`, for the PAM reason above), the GDM session
  entry, and the `/run/opengl-driver` glue that lets nix-built GL apps find the
  host Mesa driver — the non-NixOS GPU problem `nixGL` otherwise solves.

**Setup on a new Fedora machine:**

```bash
home-manager switch --flake ~/dotfiles#default --impure   # first, generates the GPU setup script
./scripts/fedora-bootstrap.sh                             # then the system layer (sudo)
```

Then log out and pick Hyprland from the gear menu on the GDM login screen.
To try it without logging out of GNOME, switch to a free TTY (`ctrl+alt+F3`)
and run `~/.local/bin/hyprland-session`.

## Notes

- **GUI apps / casks** are *not* managed here (macOS: Homebrew casks like `ghostty`,
  `raycast`, `hiddenbar`; Linux: your distro's package manager). CLI formulae that
  nix now provides can be uninstalled by whichever account owns Homebrew. On Linux
  the terminal is nix-provided `foot`; on macOS it's the `ghostty` cask.
- **Neovim LSPs/formatters** are managed by Mason inside nvim, not nix.
- `--impure` is required on every switch because the username is read from the
  environment.
