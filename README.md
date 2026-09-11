# porteightyeighty Dotfiles

A reproducible dev environment (macOS or Linux) driven by a **Nix flake + [home-manager](https://github.com/nix-community/home-manager)**.

It's a **hybrid** setup:

- **Native home-manager modules** for simple/standalone tools (`git`, `tmux`).
- **Symlinked configs** for everything that's edited often (`nvim`, `yazi`,
  `ghostty`, `zsh`). These are out-of-store symlinks back
  into this repo, so edits take effect immediately — no rebuild required.
- CLI tools come from nix (`home.packages`); language runtimes stay on their own
  managers (`nvm`, `rbenv`, `sdkman`); GUI apps stay on Homebrew casks.

The config is **portable across accounts and platforms**: the user, home directory,
and system are all read from the environment at build time (`$USER`, `$HOME`,
`builtins.currentSystem`), so the same flake works for any login on macOS or Linux
without enumerating usernames or architectures. (This is why switches use
`--impure`.) Git identity is kept out of the repo — each account provides its own
untracked `~/.config/git/config.local`.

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

The desktop is Hyprland, config symlinked out-of-store from this repo so edits
in the working tree take effect with `hyprctl reload` — no rebuild.

`dot-config/hypr/hyprland.lua` is **Hyprland's own shipped default config**,
verbatim except for the three program variables in the `MY PROGRAMS` section
(ghostty / yazi / fuzzel instead of kitty / dolphin / hyprlauncher). Diff it
against the stock file any time to see exactly what has been customised:

```bash
diff "$(dirname "$(readlink -f "$(command -v Hyprland)")")/../share/hypr/hyprland.lua" \
     ~/dotfiles/dot-config/hypr/hyprland.lua
```

A bar (waybar), notifications (mako), screenshots (grim + slurp) and an idle
ladder (hypridle + swaylock) have since been added on top.
Everything beyond that — wallpaper, clipboard history, theming — is deliberately
absent; add each when you actually want it: a line in `home.packages` and a few
in the config.

**The lock screen is the one piece that cannot come from nix.** PAM's
`pam_unix` verifies passwords through the setuid-root `unix_chkpwd` helper, and
the nix store cannot carry a setuid bit, so a nix-built locker (hyprlock
included) rejects every correct password. `swaylock` therefore comes from `dnf`
via `fedora-bootstrap.sh`, linking Fedora's libpam and its setuid helper. If a
locker ever starts refusing a password you know is right, check which one is
on `PATH` — that is this problem resurfacing.

Idle behaviour lives in `dot-config/hypr/hypridle.conf` (hyprlang, not Lua —
hypridle is a separate daemon): dim at 5m, lock at 10m, screen off at 11m,
suspend at 30m, and lock before sleep so closing the lid is safe. `SUPER+L`
locks on demand. Everything locks via `loginctl lock-session`, so the locker is
named in exactly one place.

**Lua, not `hyprland.conf`.** As of 0.56 Hyprland looks for `hyprland.lua`
first and only falls back to the legacy hyprlang `.conf` parser; the legacy
default generator is now a stub that tells you not to use it. The Lua config
also ships LuaLS type definitions at `share/hypr/stubs/hl.meta.lua`, so nvim
can complete and typecheck the config.

**Where each piece comes from:**

- **Compositor — nix.** Fedora dropped the package after F42.
- **System layer — `dnf`,** via `scripts/fedora-bootstrap.sh`: a handful of
  packages (including `swaylock`, for the PAM reason above),
  the GDM session entry, and the `/run/opengl-driver` glue that lets
  nix-built GL apps find the host Mesa driver (home-manager generates the
  setup script; this is the non-NixOS GPU problem `nixGL` otherwise solves,
  done once system-wide rather than per-command).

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
  nix now provides can be uninstalled by whichever account owns Homebrew.
- **Neovim LSPs/formatters** are managed by Mason inside nvim, not nix.
- `--impure` is required on every switch because the username is read from the
  environment.
