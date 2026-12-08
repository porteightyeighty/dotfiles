---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal    = "foot"
local fileManager = "foot -e yazi"
local menu        = "fuzzel"


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER" -- Sets "Windows" key as main modifier

-- Example binds, see https://wiki.hypr.land/Configuring/Basics/Binds/ for more
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd(terminal), { description = "Terminal (foot)" })
local closeWindowBind = hl.bind(mainMod .. " + Q", hl.dsp.window.close(), { description = "Close window" })
-- closeWindowBind:set_enabled(false)
hl.bind(mainMod .. " + M",
	hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"),
	{ description = "Exit Hyprland" })
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager), { description = "File manager (yazi)" })
hl.bind(mainMod .. " + T", hl.dsp.window.float({ action = "toggle" }), { description = "Toggle float" })
hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd(menu), { description = "Launcher (fuzzel)" })
hl.bind(mainMod .. " + comma", hl.dsp.exec_cmd("settings"), { description = "Settings" })
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo(), { description = "Pseudo-tile" })
-- Resets to dwindle on `hyprctl reload`, matching looknfeel.lua.
local layout = "dwindle"
hl.bind(mainMod .. " + O", function()
	layout = layout == "dwindle" and "master" or "dwindle"
	hl.config({ general = { layout = layout } })
end, { description = "Toggle layout (dwindle/master)" })
-- Moved off SUPER+J, now "focus down" — colliding binds both fire.
hl.bind(mainMod .. " + SHIFT + T", function()
	hl.dispatch(hl.dsp.layout(layout == "master" and "orientationcycle left top" or "togglesplit"))
end, { description = "Flip split/orientation" })
-- shortcut: assumes <=10 windows per workspace, raise if needed.
local function repeat_layout(msg)
	for _ = 1, 10 do hl.dispatch(hl.dsp.layout(msg)) end
end
hl.bind(mainMod .. " + equal", function()
	if layout == "master" then
		repeat_layout("addmaster") -- all-master with an empty stack = equal rows/columns
	else
		hl.dispatch(hl.dsp.layout("splitratio 1 exact"))
	end
end, { description = "Even window sizes" })
hl.bind(mainMod .. " + SHIFT + equal", function()
	if layout == "master" then repeat_layout("removemaster") end
end, { description = "Back to one main window (master)" })
hl.bind(mainMod .. " + slash", hl.dsp.exec_cmd("hypr-bindings"), { description = "Keybinding cheatsheet" })

-- fullscreen covers the bar; maximized fills the layout slot but keeps gaps,
-- border and bar.
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ action = "toggle" }), { description = "Fullscreen" })
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ action = "toggle", mode = "maximized" }),
	{ description = "Maximize (keep gaps & bar)" })

-- Focus and window movement, on both hjkl and the arrows. move({ direction })
-- rearranges within the layout; move({ workspace }) below sends elsewhere.
local directions = {
	{ key = "h", arrow = "left",  direction = "left" },
	{ key = "j", arrow = "down",  direction = "down" },
	{ key = "k", arrow = "up",    direction = "up" },
	{ key = "l", arrow = "right", direction = "right" },
}

for _, d in ipairs(directions) do
	for _, key in ipairs({ d.key, d.arrow }) do
		hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ direction = d.direction }),
			{ description = "Focus " .. d.direction })
		hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = d.direction }),
			{ description = "Move window " .. d.direction })
	end
end

-- Resize submap. Modal layer:
-- bare hjkl/arrows resize repeatedly, escape leaves. Also what waybar's
-- hyprland/submap module displays.
--
-- No `catchall` bind: it fires on any key, hjkl included, so it would exit the
-- submap after a single resize.
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.submap("resize"), { description = "Resize mode (hjkl)" })

-- Dwindle stores a manual resize as the parent's split ratio, so resetting
-- that to an even 1.0 undoes it; floating windows just get re-centred.
local function resetWindowSize()
	local w = hl.get_active_window()
	if not w then return end
	if w.floating then
		local mon = w.monitor
		hl.dispatch(hl.dsp.window.resize({
			x = math.floor(mon.width * 0.6),
			y = math.floor(mon.height * 0.6),
			relative = false,
		}))
		hl.dispatch(hl.dsp.window.center())
	else
		hl.dispatch(hl.dsp.layout("splitratio 1 exact"))
	end
end

hl.define_submap("resize", function()
	local step = 40

	for _, d in ipairs(directions) do
		local delta = ({
			left  = { x = -step, y = 0 },
			right = { x = step, y = 0 },
			up    = { x = 0, y = -step },
			down  = { x = 0, y = step },
		})[d.direction]

		for _, key in ipairs({ d.key, d.arrow }) do
			hl.bind(key, hl.dsp.window.resize({ x = delta.x, y = delta.y, relative = true }),
				{ repeating = true, description = "Resize " .. d.direction })
		end
	end

	hl.bind("r", resetWindowSize, { description = "Reset window size" })
	hl.bind("escape", hl.dsp.submap("reset"), { description = "Exit resize mode" })
	hl.bind("return", hl.dsp.submap("reset"), { description = "Exit resize mode" })
end)

hl.bind(mainMod .. " + BACKSPACE", resetWindowSize, { description = "Reset window size" })

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
	local key = i % 10 -- 10 maps to key 0
	hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }), { description = "Workspace " .. i })
	hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }),
		{ description = "Move to workspace " .. i })
end

-- Example special workspace (scratchpad)
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"), { description = "Scratchpad (toggle special)" })
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }),
	{ description = "Move to scratchpad" })

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "Next workspace" })
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }), { description = "Previous workspace" })

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Move window (drag)" })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Resize window (drag)" })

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

hl.bind("Print", screenshot('-g "$(slurp)"'), { description = "Screenshot region" }) -- region select
hl.bind("SHIFT + Print", screenshot(""), { description = "Screenshot full output" }) -- whole output

local function send_shortcut_once(mods, key)
	return function()
		-- down/up split works around hyprland#14099 leaving synthetic keys stuck.
		hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "down" }))
		hl.timer(function()
			hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "up" }))
		end, { timeout = 50, type = "oneshot" })
	end
end

-- Terminal tag set in windows.lua; dynamic tags carry a trailing '*'.
local function active_window_is_terminal()
	local w = hl.get_active_window()
	if not w then return false end
	for _, tag in ipairs(w.tags or {}) do
		if tag:gsub("%*$", "") == "terminal" then return true end
	end
	return false
end

local function universal_clipboard(default_mods, default_key, terminal_mods, terminal_key)
	return function()
		if active_window_is_terminal() then
			send_shortcut_once(terminal_mods, terminal_key)()
		else
			send_shortcut_once(default_mods, default_key)()
		end
	end
end

hl.bind(mainMod .. " + C", universal_clipboard("CTRL", "C", "CTRL", "Insert"), { description = "Universal copy" })
hl.bind(mainMod .. " + V", universal_clipboard("CTRL", "V", "SHIFT", "Insert"), { description = "Universal paste" })
hl.bind(mainMod .. " + X", send_shortcut_once("CTRL", "X"), { description = "Universal cut" })

hl.bind(mainMod .. " + CTRL + V",
	hl.dsp.exec_cmd("cliphist list | fuzzel --dmenu | cliphist decode | wl-copy"),
	{ description = "Clipboard history" })

-- Lock via logind, so this bind, the idle timer and lid-close share one path;
-- hypridle.conf's lock_cmd is the only place the locker is named. CTRL because
-- plain SUPER+L is "focus right".
hl.bind(mainMod .. " + CTRL + L", hl.dsp.exec_cmd("loginctl lock-session"), { description = "Lock session" })

-- Keyboard pickers for network and bluetooth, mirroring Omarchy's binds but on
-- NM-compatible TUIs (wifitui / bluetui). `picker` focuses the floating window
-- if it's already open instead of spawning a duplicate.
hl.bind(mainMod .. " + CTRL + W", hl.dsp.exec_cmd("picker wifitui"), { description = "WiFi picker (wifitui)" })
hl.bind(mainMod .. " + CTRL + B", hl.dsp.exec_cmd("picker bluetui"), { description = "Bluetooth picker (bluetui)" })
hl.bind(mainMod .. " + CTRL + A", hl.dsp.exec_cmd("picker wiremix"), { description = "Audio picker (wiremix)" })

hl.bind(mainMod .. " + CTRL + T", hl.dsp.exec_cmd("theme-set toggle"), { description = "Toggle light/dark" })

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

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("swayosd-client --output-volume raise"),
	{ locked = true, repeating = true, description = "Volume up" })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("swayosd-client --output-volume lower"),
	{ locked = true, repeating = true, description = "Volume down" })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("swayosd-client --output-volume mute-toggle"),
	{ locked = true, repeating = true, description = "Toggle mute" })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("swayosd-client --input-volume mute-toggle"),
	{ locked = true, repeating = true, description = "Toggle mic mute" })
hl.bind("XF86MonBrightnessUp", brightness("5%+"), { locked = true, repeating = true, description = "Brightness up" })
hl.bind("XF86MonBrightnessDown", brightness("5%-"), { locked = true, repeating = true, description = "Brightness down" })

-- Requires playerctl
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true, description = "Media next" })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Media play/pause" })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Media play/pause" })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true, description = "Media previous" })
