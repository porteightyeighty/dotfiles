------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
-- scale pinned to 1: "auto" picks 1.5 on this ~157 DPI panel, upscaling
-- everything from a logical 1280x720. GNOME ran it at 1.0.
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})
