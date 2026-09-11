---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal    = "ghostty"
local fileManager = "ghostty -e yazi"
local menu        = "fuzzel"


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
-- Moved off SUPER+J, now "focus down" — colliding binds both fire.
hl.bind(mainMod .. " + T", hl.dsp.layout("togglesplit"))    -- dwindle only

-- fullscreen covers the bar; maximized fills the layout slot but keeps gaps,
-- border and bar.
hl.bind(mainMod .. " + F",           hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind(mainMod .. " + SHIFT + F",   hl.dsp.window.fullscreen({ action = "toggle", mode = "maximized" }))

-- Focus and window movement, on both hjkl and the arrows. move({ direction })
-- rearranges within the layout; move({ workspace }) below sends elsewhere.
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

-- Resize submap (SUPER+R is the launcher, so this is shifted). Modal layer:
-- bare hjkl/arrows resize repeatedly, escape leaves. Also what waybar's
-- hyprland/submap module displays.
--
-- No `catchall` bind: it fires on any key, hjkl included, so it would exit the
-- submap after a single resize.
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

-- Screenshots. grim to stdout, so it lands in the clipboard and a dated file
-- in one pass. SUPER+SHIFT+S is the scratchpad, so these sit on Print.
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

-- Clipboard history. SUPER+V is float-toggle, so the picker is shifted.
hl.bind(mainMod .. " + SHIFT + V",
        hl.dsp.exec_cmd("cliphist list | fuzzel --dmenu | cliphist decode | wl-copy"))

-- Lock via logind, so this bind, the idle timer and lid-close share one path;
-- hypridle.conf's lock_cmd is the only place the locker is named. CTRL because
-- plain SUPER+L is "focus right".
hl.bind(mainMod .. " + CTRL + L", hl.dsp.exec_cmd("loginctl lock-session"))

-- Laptop multimedia keys, routed through swayosd-client so each press draws an
-- OSD. swayosd drives WirePlumber itself, but not brightness: its --brightness
-- needs a system-wide udev rule and this is not NixOS. So brightnessctl does
-- the write and swayosd is told what to draw.
local function brightness(arg)
    return hl.dsp.exec_cmd(
        "brightnessctl -e4 -n2 set " .. arg .. " && " ..
        "swayosd-client --custom-progress " ..
        "$(brightnessctl -m | awk -F, '{gsub(/%/,\"\",$4); print $4/100}') " ..
        "--custom-icon display-brightness-symbolic"
    )
end

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("swayosd-client --output-volume raise"),       { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("swayosd-client --output-volume lower"),       { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("swayosd-client --output-volume mute-toggle"), { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("swayosd-client --input-volume mute-toggle"),  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   brightness("5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", brightness("5%-"), { locked = true, repeating = true })

-- Requires playerctl
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
