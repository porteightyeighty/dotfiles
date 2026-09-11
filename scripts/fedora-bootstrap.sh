#!/usr/bin/env bash
# The system layer — everything home-manager can't own (root-level packages and
# the GDM session entry). Idempotent: safe to re-run.
#
#   ./scripts/fedora-bootstrap.sh
#
# Everything above this layer lives in home.nix. Keeping the imperative part
# small, listed, and version-controlled is the deliberate tradeoff of running
# home-manager on Fedora instead of NixOS.
set -euo pipefail

# ── System packages ───────────────────────────────────────────────────────
# pipewire, wireplumber (provides wpctl, used by the stock volume binds) and
# xdg-user-dirs ship with a Fedora Workstation install, so this is a no-op
# there — it's here for a minimal/netinstall base.
#
# swaylock is the one desktop package that CANNOT come from nix, and the reason
# is worth keeping here so nobody "tidies" it into home.packages: PAM's
# pam_unix verifies passwords by shelling out to unix_chkpwd, which has to be
# setuid root to read /etc/shadow. The nix store cannot carry a setuid bit, so
# a nix-built locker — hyprlock included — rejects every correct password. The
# dnf build links Fedora's libpam and its setuid helper, and ships
# /etc/pam.d/swaylock, so it needs no further PAM setup. hypridle drives it;
# that half is a normal nix package in home.nix.
#
# Note there is deliberately NO polkit agent: the stock hyprland.lua starts
# nothing at login. When you hit an app that needs to prompt for privileges,
# add one then — `mate-polkit` from Fedora, or `hyprpolkitagent` from nixpkgs,
# plus an autostart line in the config. (Fedora retired `polkit-gnome` in F43,
# same as it retired `hyprland`.)
SYSTEM_PKGS=(
  pipewire
  wireplumber
  xdg-user-dirs
  swaylock       # lock screen — see the PAM note above
)

echo "==> Installing system packages"
sudo dnf install -y "${SYSTEM_PKGS[@]}"

# ── GPU drivers for nix packages ──────────────────────────────────────────
# nixpkgs' Mesa looks for the DRI driver in /run/opengl-driver, which doesn't
# exist on a normal FHS distro — so nix-built GL apps (the compositor included)
# find no driver and fall back to software rendering or fail outright.
# home-manager ships the fix: a tmpfiles.d rule that points /run/opengl-driver
# at the host's Mesa. This is the non-NixOS GPU glue that `nixGL` otherwise
# provides, except it's set up once system-wide instead of wrapping each
# command. On a proprietary NVIDIA driver you'd need version-matched nixGL
# instead; on Mesa the host driver is ABI-compatible and this is enough.
#
# The store path is generation-specific, so resolve it from the live profile.
GPU_SETUP=$(grep -o '/nix/store/[a-z0-9]*-non-nixos-gpu/bin/non-nixos-gpu-setup' \
  "$HOME/.local/state/nix/profiles/home-manager/activate" | head -1)

if [ -n "$GPU_SETUP" ] && [ ! -e /etc/tmpfiles.d/non-nixos-gpu.conf ]; then
  echo "==> Linking /run/opengl-driver to the host Mesa"
  sudo "$GPU_SETUP"
elif [ -e /etc/tmpfiles.d/non-nixos-gpu.conf ]; then
  echo "==> GPU driver glue already installed"
else
  echo "!! non-nixos-gpu-setup not found — run home-manager switch first" >&2
  exit 1
fi

# ── GDM session entry ─────────────────────────────────────────────────────
# GDM runs as its own user and only reads system data dirs, so this cannot be
# a ~/.local/share file. It points at the wrapper in dot-local/bin, which
# sources the home-manager environment before exec'ing the compositor.
SESSION_FILE=/usr/share/wayland-sessions/hyprland.desktop

echo "==> Installing $SESSION_FILE"
sudo install -d /usr/share/wayland-sessions
sudo tee "$SESSION_FILE" >/dev/null <<DESKTOP
[Desktop Entry]
Name=Hyprland
Comment=Dynamic tiling Wayland compositor (nix-managed, see ~/dotfiles)
Exec=$HOME/.local/bin/hyprland-session
Type=Application
DesktopNames=Hyprland
DESKTOP

echo
echo "Done. Next:"
echo "  Log out, pick Hyprland from the gear menu on the GDM login screen."
echo
echo "To test without logging out, switch to a free TTY (ctrl+alt+F3) and run:"
echo "  ~/.local/bin/hyprland-session"
