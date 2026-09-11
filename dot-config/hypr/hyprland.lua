-- This is an example Hyprland Lua config file.
-- Refer to the wiki for more information.
-- https://wiki.hypr.land/Configuring/Start/

-- Please note not all available settings / options are set here.
-- For a full list, see the wiki

-- You can (and should!!) split this configuration into multiple files
-- Create your files separately and then require them like this:
-- require("myColors")


------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
-- scale = "auto" picks 1.5 on this panel (1920x1080 on 14" is ~157 DPI, over
-- Hyprland's auto-scale threshold), giving apps a logical 1280x720 canvas that
-- gets upscaled — everything 50% larger and softer. GNOME ran this display at
-- 1.0, so pin it.
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})


---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal    = "ghostty"
local fileManager = "ghostty -e yazi"
local menu        = "fuzzel"


-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
--
-- These run on every compositor start. waybar, mako and the two tray apps
-- handle being started twice gracefully — waybar exits if another instance
-- holds the layer-shell surface, the other three exit if another already owns
-- their D-Bus name — so a stray restart is harmless rather than a duplicate.
--
-- hypridle and hyprpolkitagent do NOT self-deduplicate; both were checked by
-- starting a second copy, and both times two processes sat there side by side.
-- For hypridle that means two independent sets of idle timers. So both get an
-- explicit guard.
--
-- The guards are not spelled the same way, and the difference matters.
-- `pidof hypridle` is fine — the name is short and the binary unwrapped.
-- hyprpolkitagent is neither: nix wraps it, and Linux truncates a process's
-- comm to 15 characters, so it appears as ".hyprpolkitagen" and plain
-- `pidof hyprpolkitagent` never matches.
--
-- The obvious fix, `pgrep -f`, is worse than useless here: the guard's own
-- shell command line contains the string it searches for, so it always finds
-- itself, always concludes the agent is running, and never starts it. Matching
-- against comm instead sidesteps that entirely. The pattern accepts both the
-- wrapped and unwrapped spellings so it keeps working if nix stops wrapping.
--
-- hyprpolkitagent is what puts a password prompt on screen when something
-- wants privileges (pkexec, gnome-disks, firmware updates). Without an agent
-- running, those requests fail with no dialog and often no error at all.
-- The path is spelled out to libexec on purpose: the package installs the
-- binary there rather than in bin, so a bare name does not resolve on PATH.
-- ~/.nix-profile rather than a store path, so it survives a generation bump.
--
-- 1Password and Mullvad live in ~/.config/autostart as XDG .desktop entries,
-- which GNOME honours and bare Hyprland does not — there is no XDG autostart
-- implementation here, so they have to be listed explicitly. Both want the
-- system tray, which waybar provides, so they start after it.
--
-- 1Password matters beyond convenience: git commits are SSH-signed through
-- its agent socket, so without it running every commit fails to sign.
-- Mullvad's actual VPN connection comes from mullvad-daemon, a system service
-- that runs regardless — this is only the tray GUI.
hl.on("hyprland.start", function ()
  hl.exec_cmd("waybar")
  hl.exec_cmd("mako")
  hl.exec_cmd("pidof hypridle >/dev/null || hypridle")
  hl.exec_cmd("pgrep -x '[.]?hyprpolkitagen[t]?' >/dev/null || $HOME/.nix-profile/libexec/hyprpolkitagent")
  hl.exec_cmd("/opt/1Password/1password --silent")
  -- Quoted: exec_cmd goes through a shell and the path contains a space.
  hl.exec_cmd("'/opt/Mullvad VPN/mullvad-vpn'")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")


-----------------------
----- PERMISSIONS -----
-----------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Permissions/
-- Please note permission changes here require a Hyprland restart and are not applied on-the-fly
-- for security reasons

-- hl.config({
--   ecosystem = {
--     enforce_permissions = true,
--   },
-- })

-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")


-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/Configuring/Basics/Variables/
hl.config({
    general = {
        gaps_in  = 5,
        gaps_out = 20,

        border_size = 2,

        col = {
            active_border   = { colors = {"rgba(33ccffee)", "rgba(00ff99ee)"}, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },

        -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
        resize_on_border = false,

        -- Please see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Tearing/ before you turn this on
        allow_tearing = false,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,

        -- Change transparency of focused and unfocused windows
        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        blur = {
            enabled   = true,
            size      = 3,
            passes    = 1,
            vibrancy  = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },
})

-- Default curves and animations, see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Animations/
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })

-- Default springs
hl.curve("easy",           { type = "spring", mass = 1, stiffness = 238.1191, dampening = 24.21279333 })

hl.animation({ leaf = "global",        enabled = true,  speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true,  speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true,  speed = 4.79, spring = "easy" })
hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 4.1,  spring = "easy",         style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true,  speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true,  speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true,  speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true,  speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true,  speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true,  speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true,  speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true,  speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true,  speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "zoomFactor",    enabled = true,  speed = 7,    bezier = "quick" })

-- Ref https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/
-- "Smart gaps" / "No gaps when only"
-- uncomment all if you wish to use that.
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({
--     name  = "no-gaps-wtv1",
--     match = { float = false, workspace = "w[tv1]" },
--     border_size = 0,
--     rounding    = 0,
-- })
-- hl.window_rule({
--     name  = "no-gaps-f1",
--     match = { float = false, workspace = "f[1]" },
--     border_size = 0,
--     rounding    = 0,
-- })

-- See https://wiki.hypr.land/Configuring/Layouts/Dwindle-Layout/ for more
hl.config({
    dwindle = {
        preserve_split = true, -- You probably want this
    },
})

-- See https://wiki.hypr.land/Configuring/Layouts/Master-Layout/ for more
hl.config({
    master = {
        new_status = "master",
    },
})

-- See https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/ for more
hl.config({
    scrolling = {
        fullscreen_on_one_column = true,
    },
})

----------------
----  MISC  ----
----------------

hl.config({
    misc = {
        force_default_wallpaper = -1,    -- Set to 0 or 1 to disable the anime mascot wallpapers
        disable_hyprland_logo   = false, -- If true disables the random hyprland logo / anime girl background. :(
    },
})


---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,

        sensitivity = 0, -- -1.0 - 1.0, 0 means no modification.

        touchpad = {
            natural_scroll = true,
        },
    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace"
})

-- Example per-device config
-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Devices/ for more
hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER" -- Sets "Windows" key as main modifier

-- Example binds, see https://wiki.hypr.land/Configuring/Basics/Binds/ for more
hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd(terminal))
local closeWindowBind = hl.bind(mainMod .. " + C", hl.dsp.window.close())
-- closeWindowBind:set_enabled(false)
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
-- Moved off SUPER+J, which is now the hjkl "focus down" bind — two binds on
-- one key both fire rather than the later one winning. T for togglesplit.
hl.bind(mainMod .. " + T", hl.dsp.layout("togglesplit"))    -- dwindle only

-- Fullscreen. The stock config binds pseudo, float and close but nothing for
-- fullscreen at all, which is the one every tiling setup is expected to have.
--
-- "fullscreen" is the real thing: no gaps, no border, covers the bar.
-- "maximized" fills the window's slot in the layout but keeps the gaps, the
-- border and the bar — the more useful of the two day to day.
hl.bind(mainMod .. " + F",           hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind(mainMod .. " + SHIFT + F",   hl.dsp.window.fullscreen({ action = "toggle", mode = "maximized" }))

-- Focus and window movement, on both hjkl and the arrow keys. Generated rather
-- than written out sixteen times, the same way the workspace binds below are.
--
-- window.move({ direction }) rearranges a window inside the layout; the
-- window.move({ workspace }) further down sends it to another workspace. Same
-- dispatcher, different argument, and SHIFT+hjkl vs SHIFT+[0-9] keeps them
-- from colliding.
local directions = {
    { key = "h", arrow = "left",  direction = "left"  },
    { key = "j", arrow = "down",  direction = "down"  },
    { key = "k", arrow = "up",    direction = "up"    },
    { key = "l", arrow = "right", direction = "right" },
}

for _, d in ipairs(directions) do
    for _, key in ipairs({ d.key, d.arrow }) do
        hl.bind(mainMod .. " + " .. key,           hl.dsp.focus({ direction = d.direction }))
        hl.bind(mainMod .. " + SHIFT + " .. key,   hl.dsp.window.move({ direction = d.direction }))
    end
end

-- Resize submap. SUPER+R is the launcher, so this is shifted.
--
-- A submap is a modal layer: SUPER+SHIFT+R enters it, after which bare hjkl
-- and the arrows resize the focused window repeatedly without holding any
-- modifier, and escape leaves. This is also what finally gives waybar's
-- hyprland/submap module something to display — it has been in the bar config
-- since the beginning showing nothing, because no submap existed.
--
-- Each key grows or shrinks the window in the direction it points: l widens,
-- h narrows, j grows downward, k shrinks upward.
--
-- Note there is deliberately no `catchall` bind here. It fires on *any* key,
-- hjkl included, so it would drop out of the submap after a single resize.
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.submap("resize"))

hl.define_submap("resize", function ()
    local step = 40

    for _, d in ipairs(directions) do
        local delta = ({
            left  = { x = -step, y = 0     },
            right = { x =  step, y = 0     },
            up    = { x = 0,     y = -step },
            down  = { x = 0,     y =  step },
        })[d.direction]

        for _, key in ipairs({ d.key, d.arrow }) do
            hl.bind(key, hl.dsp.window.resize({ x = delta.x, y = delta.y, relative = true }),
                    { repeating = true })
        end
    end

    hl.bind("escape", hl.dsp.submap("reset"))
    hl.bind("return", hl.dsp.submap("reset"))
end)

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key,             hl.dsp.focus({ workspace = i}))
    hl.bind(mainMod .. " + SHIFT + " .. key,     hl.dsp.window.move({ workspace = i }))
end

-- Example special workspace (scratchpad)
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Screenshots. grim captures, slurp picks the region; the capture goes to
-- stdout so it can land in both the clipboard and a dated file in one pass.
-- SUPER+SHIFT+S is already the scratchpad, so these sit on Print.
local screenshotDir = "$HOME/Pictures/Screenshots"
local function screenshot(grimArgs)
    return hl.dsp.exec_cmd(
        "mkdir -p " .. screenshotDir .. " && " ..
        "grim " .. grimArgs .. " - | " ..
        "tee " .. screenshotDir .. "/$(date +%Y-%m-%d_%H-%M-%S).png | wl-copy"
    )
end

hl.bind("Print",           screenshot('-g "$(slurp)"')) -- region select
hl.bind("SHIFT + Print",   screenshot(""))              -- whole output

-- Lock. Goes through logind rather than running swaylock directly, so this
-- bind, the idle timer and lid-close all take the same path — hypridle.conf's
-- lock_cmd is the single place the locker is named.
--
-- That locker is swaylock from dnf, not nix: pam_unix shells out to
-- unix_chkpwd to read /etc/shadow and that helper must be setuid root, which
-- the nix store cannot express, so a nix-built locker (hyprlock included)
-- rejects every correct password.
--
-- CTRL is in there because plain SUPER+L is the hjkl "focus right" bind. Two
-- binds on one key both fire — Hyprland stacks them rather than letting the
-- later one win — so SUPER+L would have moved focus and locked the screen.
hl.bind(mainMod .. " + CTRL + L", hl.dsp.exec_cmd("loginctl lock-session"))

-- Laptop multimedia keys for volume and LCD brightness
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })

-- Requires playerctl
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- and https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})
