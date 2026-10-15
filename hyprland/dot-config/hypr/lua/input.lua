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
        -- Must stay true: the HDMI output lives on the secondary (NVIDIA) GPU,
        -- and aquamarine's cross-GPU hardware-cursor blit fails there every time
        -- ("Backend requires blit, but cursor blit failed"). Hyprland retries the
        -- blit on every mouse motion event, pegging a core and leaking an EGL
        -- image per attempt. Software cursors skip that path entirely.
        -- Known trade-off: GDM's greeter leaves its cursor in the NVIDIA cursor
        -- plane and Hyprland won't clear it with software cursors (ghost cursor).
        no_hardware_cursors      = true,
    },
})

-- Per-device configuration
hl.device({
    name           = "kensington-expert-wireless-tb-mouse",
    natural_scroll = false,
    sensitivity    = 0.1,
})

hl.device({
    name = "keychron-keychron-k6-pro",
    kb_options = "ctrl:nocaps"
})

-- Binds match keysyms through the global keymap (input.kb_options above), which
-- lacks the alt/win swap, so the Blade's super key would match as Alt_L.
-- resolve_binds_by_sym makes binds use this device's keymap; needed for
-- binds on the Super_L key itself (release binds).
for _, name in ipairs({ "razer-razer-blade-1", "razer-razer-blade-2", "razer-razer-blade-3" }) do
    hl.device({
        name                 = name,
        kb_options           = "ctrl:nocaps,altwin:swap_lalt_lwin",
        resolve_binds_by_sym = true,
    })
end
