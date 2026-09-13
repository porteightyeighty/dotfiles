# Hyprland backlog — ideas from Omarchy not yet adopted

Source: `github.com/omacom/omarchy`, `default/hypr/*` and `config/hypr/*`, read
2026-09-11. Everything here is a deliberate "not now", not an oversight.
Roughly ordered by payoff.

## Input and environment

- **`kb_options = compose:caps`** — turns the otherwise-dead Caps Lock into a
  compose key. Ours is empty.
- **Keyboard repeat.** Omarchy sets `repeat_rate = 40`, `repeat_delay = 250`.
  Hyprland's defaults are 25/600, which is what we're on.
- **`numlock_by_default = true`.**
- **Touchpad `clickfinger_behavior = true`** (two-finger click = right-click,
  rather than the lower-right corner) and **`scroll_factor = 0.4`**, which tames
  Wayland's fast scrolling.
- **Per-terminal scroll speed:** `windowrule = match:class com.mitchellh.ghostty,
  scroll_touchpad 0.2`. Ghostty specifically scrolls far too fast by default.
  Moot on Linux now that the terminal is foot; only relevant if ghostty is
  reinstated there.
- **Wayland env forcing** (`default/hypr/envs.conf`) — we set none of
  `GDK_BACKEND=wayland,x11,*`, `QT_QPA_PLATFORM=wayland;xcb`,
  `MOZ_ENABLE_WAYLAND=1`, `ELECTRON_OZONE_PLATFORM_HINT=wayland`,
  `OZONE_PLATFORM=wayland`. Note `dot-local/bin/hyprland-session` already
  exports `XDG_CURRENT_DESKTOP`, `XDG_SESSION_DESKTOP` and `XDG_SESSION_TYPE`.
- **`xwayland { force_zero_scaling = true }`** — stops XWayland apps rendering
  blurry on a scaled output. Moot while scale is pinned to 1, relevant if an
  external monitor ever gets a different one.

## Laptop behaviour

- **Lid switch.** Omarchy binds `switch:on:Lid Switch` / `switch:off:Lid Switch`
  to turn the internal display off and on, gated on whether external monitors
  are attached. We have no lid handling — closing the lid relies on logind.
- **`cursor { hide_on_key_press = true }`** — hides the pointer while typing.
- **`cursor { warp_on_change_workspace = 1 }`.**
- **`binds { hide_special_on_workspace_change = true }`** — the scratchpad
  currently stays open when you switch away from it.
- **`misc { focus_on_activate = true }`** — apps that request focus get it.
- **`misc { anr_missed_pings = 3 }`** — earlier "not responding" detection.
- **`key_press_enables_dpms` / `mouse_move_enables_dpms`.** Worth checking
  whether the 660s DPMS-off listener already wakes reliably without these.

## Theming

Done, via `theme-set`. Themes live in `dot-config/themes/<name>/` and everything
reads them through `~/.config/theme/current`, so switching is a symlink repoint
plus a daemon reload — no rebuild. Covers hypr borders, waybar, mako, swaylock,
fuzzel, swayosd, btop and the swaybg wallpaper.

Still open:

- **GTK is outside the switch.** `gtk.*` in `home.nix` pins adw-gtk3-dark for
  every theme. Wiring it into `theme-set` would mean runtime `gsettings` writes
  that the next `hms` silently reverts. The visible cost is `rose-pine-dawn`:
  a light bar against dark GTK file dialogs.
- **Ghostty (macOS) and nvim are not themed by it**, deliberately. nvim happens
  to match the default anyway — it is already on `rose-pine-main`, and its
  `<leader>tt` toggle mirrors `rose-pine` / `rose-pine-dawn`. Ghostty stays on
  Dracula+.
- **Adding a theme means writing six files by hand.** Fine for now; if it starts
  to grate, generate them from one palette table.
- **No wallpapers ship.** Every theme falls back to its flat `background`
  colour. Drop an image at `themes/<name>/wallpaper` to change that.

## Window rules worth revisiting

Beyond the PiP and file-dialog rules now in `hypr/modules/windows.lua`:

- **Uniform opacity via tags.** Omarchy tags every window `default-opacity`,
  lets apps opt out with `tag -default-opacity`, then applies `opacity 0.985
  0.96` to what's left — media apps (mpv, vlc, zoom, OBS) and browsers excluded.
  A cleaner pattern than per-app opacity rules. We run fully opaque today.
- **Hide the screen-sharing bar:** `windowrule = workspace special silent,
  match:title .*is sharing.*`. Chromium's "Hide" button on it is broken under
  Wayland.
- **`tile on`** for chromium-based browsers, working around an `--app` mode bug.
- **`idle_inhibit always`** on a `noidle` tag — stops the idle ladder firing
  during video.
- **1Password, Steam, JetBrains, QEMU** rules in `default/hypr/apps/`; of these
  only 1Password is relevant here.

## Screenshots

Ours is a grim/slurp/tee/wl-copy one-liner that saves and copies in one pass —
no reason to replace it. What Omarchy adds on top:

- **satty** for annotation (arrows, boxes, blur) before it hits the clipboard.
- A **notification with a thumbnail** confirming the save (`[summary~=
  "Screenshot copied & saved"]` with `max-icon-size=80` in `default/mako/core.ini`).
- **hyprpicker** on `SUPER+PRINT` for colour picking.
- **OCR text extraction** from a screenshot region.

## Notifications (mako)

- **Do-not-disturb.** `[mode=do-not-disturb] invisible=true` plus an exception
  for `notify-send`, toggled by a keybind, with a waybar indicator. We have none.
- **`group-by=app-name,summary,body`** — we group on `app-name` alone, so
  repeated identical notifications stack less well.
- **Actionable notifications:** `on-button-left=exec ...` per `[summary~=...]`.
- **Notification keybinds:** dismiss last / dismiss all / invoke / restore, on
  `SUPER+COMMA` and its modifier variants.

## Discoverability

**`bindd`, not `bind`.** Every Omarchy binding carries a description, and
`omarchy-menu-keybindings` renders them into a searchable cheatsheet from
`hyprctl binds -j`. Check whether the Lua `hl.bind` accepts a description field
in `share/hypr/stubs/hl.meta.lua`. With ~60 binds and a resize submap, a
generated cheatsheet would earn its keep.

## Launcher

`fuzzel` runs on pure defaults — no config file at all. Omarchy uses walker with
modes for apps, symbols/emoji, clipboard and calc behind one keybind. Fuzzel
can't match that, but it does take a config for font, width, colours and
`--dmenu` behaviour, which the `SUPER+SHIFT+V` clipboard picker would benefit from.

## Session management

- **uwsm.** Omarchy launches everything via `uwsm-app --`, putting each
  autostarted process in its own systemd scope — a crash doesn't take others
  with it, and everything is visible to `systemctl --user`. This is the
  principled replacement for the hand-rolled `pidof`/`pgrep` guards in
  `hypr/modules/autostart.lua`. Non-trivial on a non-NixOS setup.
- **`systemctl --user import-environment`** and `dbus-update-activation-environment
  --systemd --all` at startup — Omarchy's documented fix for slow app launches.
  `hyprland-session` sets the environment for the compositor but never pushes it
  into the systemd user manager or the D-Bus activation environment.
- **hyprlock instead of swaylock.** Same setuid `unix_chkpwd` constraint applies,
  so this is only worth revisiting for the look (blurred wallpaper background),
  not for any structural reason.

## Small things

- **Faster shutdown:** `default/systemd/faster-shutdown.conf` drops
  `DefaultTimeoutStopSec`, which is why Omarchy machines power off immediately.
- **`ecosystem { no_update_news = true }`** — suppresses the update popup.
- **`misc { disable_splash_rendering, disable_scale_notification }`.**
- **Bluetooth A2DP autoconnect** via a wireplumber drop-in.
- **`omarchy-audio-output-switch` on `SUPER+XF86AudioMute`** — cycle sinks from
  the keyboard.

## Housekeeping, unrelated to Omarchy

- ~~`config.ghostty` is not read~~ — wrong, checked 2026-09-11. Ghostty 1.3.1's
  default config path *is* `$XDG_CONFIG_HOME/ghostty/config.ghostty`, and
  `ghostty +show-config` confirms `theme = Dracula+` is live. (Config is now
  Darwin-only; Linux uses foot.)
- `~/.config/alacritty` is a broken symlink into the repo; the target is gone.
