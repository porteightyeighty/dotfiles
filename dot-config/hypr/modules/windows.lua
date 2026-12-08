--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- and https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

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

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})

-- Matches on the initial title, which is what browsers open these with, so the
-- static rules do apply.
hl.window_rule({
    name  = "pip",
    match = { title = "(Picture.?in.?[Pp]icture)" },

    float             = true,
    pin               = true,
    size              = { 600, 338 },
    move              = { "(monitor_w-window_w-40)", "(monitor_h*0.05)" },
    keep_aspect_ratio = true,
    border_size       = 0,
})

-- Picker TUIs (wifitui, bluetui, wiremix) launched by `~/.local/bin/picker`
-- into a foot window with an app-id set to the tool's name. Float and center
-- them so they read as overlays rather than tiling.
hl.window_rule({
    name  = "picker-tuis",
    match = { class = "^(wifitui|bluetui|wiremix)$" },

    float  = true,
    center = true,
    size   = { 900, 600 },
})

-- File choosers open as ordinary toplevels under the GTK portal, so they take a
-- tile without this.
hl.window_rule({
    name  = "float-file-dialogs",
    match = {
        class = "(xdg-desktop-portal-gtk|org.gnome.Nautilus)",
        title = "^(Open.*Files?|Open [Ff]older.*|Save.*Files?|Save.*As|Save|All Files|.*wants to (open|save).*|[Cc]hoose.*)",
    },

    float  = true,
    center = true,
    size   = { 875, 600 },
})

-- "terminal" tag read by the unified clipboard in bindings.lua.
hl.window_rule({
    name  = "tag-terminals",
    match = { class = "^(foot|footclient|wifitui|bluetui|wiremix)$" },

    tag = "+terminal",
})
