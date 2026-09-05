-- Input Configuration

hl.config({
    input = {
        kb_layout  = "eu",
        kb_variant = "",
        kb_model   = "",
        kb_rules   = "",
        kb_options = "ctrl:nocaps",

        follow_mouse     = 2,
        numlock_by_default = true,
        sensitivity      = 0.2,
        natural_scroll   = true,

        touchpad = {
            natural_scroll       = true,
            tap_to_click         = true,
            disable_while_typing = true,
            scroll_factor        = 0.25,
            drag_3fg             = true,
        },
    },

    binds = {
        hide_special_on_workspace_change = true,
    },

    cursor = {
        persistent_warps         = true,
        warp_on_change_workspace = true,
        -- Must stay false: GDM's greeter leaves its cursor programmed in the
        -- NVIDIA hardware-cursor plane (HDMI output), and with software
        -- cursors Hyprland never claims/clears that plane, so the greeter
        -- cursor stays frozen on screen as a second "ghost" cursor.
        no_hardware_cursors      = false,
    },
})

-- Per-device configuration
hl.device({
    name           = "kensington-expert-wireless-tb-mouse",
    natural_scroll = false,
    sensitivity    = -0.8,
})

hl.device({
    name = "keychron-keychron-k6-pro",
    kb_options = "ctrl:nocaps"
})

hl.device({ name = "razer-razer-blade-1", kb_options = "ctrl:nocaps,altwin:swap_lalt_lwin" })
hl.device({ name = "razer-razer-blade-2", kb_options = "ctrl:nocaps,altwin:swap_lalt_lwin" })
hl.device({ name = "razer-razer-blade-3", kb_options = "ctrl:nocaps,altwin:swap_lalt_lwin" })
