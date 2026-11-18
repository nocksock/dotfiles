-- Window Rules

local theme = require("lua.theme")

-- Fullscreen border styling
hl.window_rule({
    name  = "fullscreen-border",
    match = { fullscreen = true },
    border_color = {
        colors = {
            theme.alpha(theme.COLOR.GREY_950, 255),
            theme.alpha(theme.COLOR.GREY_950, 255),
        },
        angle = 90,
    },
    border_size  = theme.BORDER_SIZE_BLOCK,
})


-- Block from screen capture
hl.window_rule({
    name  = "1password-no-record",
    match = { title = "1Password" },
    suppress_event = "screenrecord",
})

hl.window_rule({
    name  = "fastmail-no-record",
    match = { title = "^chrome-app\\.fastmail" },
    suppress_event = "screenrecord",
})

hl.window_rule({
    name  = "discord-no-record",
    match = { title = "^Discord$" },
    suppress_event = "screenrecord",
})

hl.window_rule({
    name  = "cinny-no-record",
    match = { title = "^Cinny$" },
    suppress_event = "screenrecord",
})

hl.window_rule({
    name  = "whatsapp-no-record",
    match = { title = "^WhatsApp Web$" },
    suppress_event = "screenrecord",
})

hl.window_rule({
    name  = "teams-no-record",
    match = { title = "Microsoft Teams" },
    suppress_event = "screenrecord",
})

-- Workspace assignments (fallback for autostart exec rules, which can lose
-- track of flatpak/Chromium windows when the launcher process detaches)
hl.window_rule({
    name  = "fastmail-workspace",
    match = { class = "^fastmail$" },
    workspace = "1 silent",
})

hl.window_rule({
    name  = "zen-workspace",
    match = { class = "^app\\.zen_browser\\.zen$" },
    workspace = "2 silent",
})

hl.window_rule({
    name  = "spotify-workspace",
    match = { class = "^Spotify$" },
    workspace = "special:notes silent",
})

-- Gradia screenshot editor
hl.window_rule({
    name  = "gradia-float-pin",
    match = { title = "Gradia" },
    float = true,
    pin   = true,
})

hl.window_rule({
    name  = "gradia-size",
    match = { class = "Gradia" },
    float = true,
    size  = "1200 960",
})

-- float.beans (SUPER + B)
hl.window_rule({
    name  = "floatbeans",
    match = { class = "float.beans" },
    float = true,
    size  = "1400 960",
    center = true,
})

-- Float note
hl.window_rule({
    name  = "float-note",
    match = { class = "float-note" },
    float = true,
    pin   = true,
})

hl.window_rule({
    name  = "fullscreen-internal-client",
    match = { fullscreen_state_internal = 1, fullscreen_state_client = 2 },
    border_color = theme.COLOR.GREY_300,
    border_size  = theme.BORDER_SIZE_THICK,
})

hl.window_rule({
    name  = "fullscreen-internal2-client",
    match = { fullscreen_state_internal = 2, fullscreen_state_client = 2 },
    border_color = theme.COLOR.GREY_100,
    border_size  = theme.BORDER_SIZE_THICK,
})

-- GTK portal
hl.window_rule({
    name  = "gtk-portal",
    match = { class = "xdg-desktop-portal-gtk" },
    float = true,
    size  = "800 600",
})

-- Bluetui
hl.window_rule({
    name  = "bluetui",
    match = { title = "*bluetui*" },
    float = true,
    size  = "800 600",
})

-- Dmenu
hl.window_rule({
    name  = "dmenu",
    match = { class = "^dmenu$" },
    float = true,
})

-- Noctalia settings window
hl.window_rule({
    name  = "noctalia",
    match = { class = "^dev.noctalia.Noctalia$" },
    float = true,
    size  = { 1080, 920 },
})

-- Noctalia surfaces: blur, and leave animating to Noctalia
hl.layer_rule({
    name  = "noctalia",
    match = {
        namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$",
    },
    no_anim      = true,
    ignore_alpha = 0.5,
    blur         = true,
    blur_popups  = true,
})


-- Handy recording overlay (XWayland popup): undecorated, never focused, so
-- the transcription still lands in the window you were typing in
hl.window_rule({
    name  = "handy-overlay",
    match = { class = "^Handy$", initial_title = "^Recording$" },
    float            = true,
    pin              = true,
    no_focus         = true,
    no_initial_focus = true,
    border_size      = 0,
    rounding         = 0,
    no_shadow        = true,
    no_blur          = true,
    no_anim          = true,
})

-- 1Password
hl.window_rule({
    name  = "1password-float",
    match = { title = "^1Password$" },
    float = true,
})

-- Pavucontrol
hl.window_rule({
    name  = "pavucontrol",
    match = { class = "^pavucontrol$" },
    float = true,
    size  = "960 800",
})

-- Nautilus Previewer
hl.window_rule({
    name  = "nautilus-previewer",
    match = { class = "^NautilusPreviewer$" },
    float = true,
    size  = "1200 960",
})

-- Livebook
hl.window_rule({
    name  = "livebook",
    match = { title = ".*Livebook$" },
    fullscreen_state = "0 2",
})

-- float.md
hl.window_rule({
    name  = "floatmd",
    match = { class = "float.md" },
    float = true,
    pin   = false,
    size  = "1200 960",
})

