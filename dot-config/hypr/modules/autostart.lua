-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

-- Autostart. waybar, mako and the tray apps self-deduplicate; hypridle, the
-- polkit agent, swayosd, swaybg and the clipboard watchers do not, so those
-- are guarded.
--
-- The polkit agent is mate-polkit from dnf, not nixpkgs' hyprpolkitagent: the
-- nix build execs /run/wrappers/bin/polkit-agent-helper-1, which exists only on
-- NixOS. See scripts/fedora-bootstrap.sh. Its path is spelled out because the
-- package installs to libexec, and the guard matches on that path because comm
-- truncates the name to 15 characters.
--
-- The clipboard watchers take one guard between them: pgrep -f would match the
-- guard's own command line, so it matches comm instead, which can't tell the
-- two apart.
--
-- 1Password and Mullvad are XDG autostart entries, which bare Hyprland has no
-- implementation for. Both want waybar's tray, so they start after it.
-- 1Password also holds the SSH agent socket git signs commits with.
hl.on("hyprland.start", function ()
  hl.exec_cmd("waybar")
  hl.exec_cmd("mako")
  -- udiskie: auto-mounts removable drives over udisks2 and shows its tray icon
  -- in waybar. Own guard: unlike waybar/mako it won't self-deduplicate.
  hl.exec_cmd("pgrep -x udiskie >/dev/null || udiskie")
  hl.exec_cmd("pidof hypridle >/dev/null || hypridle")
  hl.exec_cmd("pidof /usr/libexec/polkit-mate-authentication-agent-1 >/dev/null || /usr/libexec/polkit-mate-authentication-agent-1")
  hl.exec_cmd("pgrep -x wl-paste >/dev/null || { wl-paste --type text --watch cliphist store & wl-paste --type image --watch cliphist store & }")

  hl.exec_cmd("pidof swayosd-server >/dev/null || swayosd-server")

  -- Tested up front: swaybg does not exit on a missing image, it just sits
  -- there logging, so a `||` fallback would never fire. Drop an image at
  -- themes/<name>/wallpaper to use one; otherwise the theme's background.
  hl.exec_cmd("pidof swaybg >/dev/null || " ..
              "{ T=\"$HOME/.config/theme/current\"; " ..
              "if [ -f \"$T/wallpaper\" ]; then swaybg -m fill -i \"$T/wallpaper\"; " ..
              "else swaybg -c \"$(cat \"$T/background\")\"; fi; }")

  -- 1Password and Mullvad are XDG autostart entries, which bare Hyprland has no
  -- implementation for. Both want waybar's tray, so they start after it.
  -- 1Password also holds the SSH agent socket git signs commits with.
  hl.exec_cmd("/opt/1Password/1password --silent")
  -- Quoted: exec_cmd goes through a shell and the path contains a space.
  -- --ozone-platform=x11 forces Xwayland: on Wayland the GUI never re-shows
  -- after minimising to the tray (mullvad/mullvadvpn-app#8610).
  hl.exec_cmd("'/opt/Mullvad VPN/mullvad-vpn' --ozone-platform=x11")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
