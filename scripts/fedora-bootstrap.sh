#!/usr/bin/env bash
# The system layer — everything home-manager can't own (root-level packages and
# the GDM session entry). Idempotent: safe to re-run. Everything above this
# layer lives in home.nix.
set -euo pipefail

# ── System packages ───────────────────────────────────────────────────────
# A no-op on Fedora Workstation, which ships all of these; here for a minimal
# base. wireplumber provides wpctl, used by the volume binds.
#
# swaylock is the one desktop package that CANNOT come from nix, so don't tidy
# it into home.packages: pam_unix verifies passwords via unix_chkpwd, which must
# be setuid root, and the store cannot carry setuid. The dnf build links
# Fedora's libpam and ships /etc/pam.d/swaylock, so it needs no PAM setup.
#
# The polkit agent is not here — hyprpolkitagent from nixpkgs, autostarted from
# hyprland.lua. mate-polkit is the dnf fallback if that ever breaks.
SYSTEM_PKGS=(
  pipewire
  wireplumber
  xdg-user-dirs
  swaylock       # lock screen — see the PAM note above
)

echo "==> Installing system packages"
sudo dnf install -y "${SYSTEM_PKGS[@]}"

# ── GPU drivers for nix packages ──────────────────────────────────────────
# nixpkgs' Mesa looks for the DRI driver in /run/opengl-driver, which no FHS
# distro has, so nix-built GL apps fall back to software rendering. Point it at
# the host Mesa with home-manager's tmpfiles.d rule — the nixGL problem, solved
# once system-wide. (Proprietary NVIDIA would need version-matched nixGL.)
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
# GDM only reads system data dirs, so this can't live in ~/.local/share. It
# points at the dot-local/bin wrapper, which sources the home-manager env.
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
