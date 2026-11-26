-- Input Configuration

-- Cintiq pen/touch mapping. Touch output doesn't honour "desc:", so resolve the
-- panel's current connector name (it moves between plugs: DP-6, DP-1, ...).
local CINTIQ = "Wacom Tech Wacom DTH246 6FQ21P1000198"
local function cintiq_output()
    for _, m in ipairs(hl.get_monitors()) do
        if m.description:find(CINTIQ, 1, true) then return m.name end
    end
    return "desc:" .. CINTIQ
end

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

        -- Pen tablets (kernel wacom driver -> libinput): absolute pen input
        -- onto the Cintiq's own screen.
        tablet = {
            output = cintiq_output(),
        },
        -- Cintiq 24 touch finger input; same mapping as the pen.
        touchdevice = {
            output = cintiq_output(),
        },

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
        -- GDM's greeter leaves its cursor in the NVIDIA cursor plane and
        -- Hyprland never touches that plane with software cursors (ghost
        -- cursor) -- see the startup toggle below.
        -- (cursor.use_cpu_buffer doesn't help: the blit fails in all modes.)
        no_hardware_cursors      = true,
    },
})

-- Clear GDM's ghost cursor: briefly enable hardware cursors so Hyprland takes
-- over every output's cursor plane, then switch back to software cursors,
-- which unsets the planes. Same as toggling the option by hand after boot.
hl.on("hyprland.start", function()
    hl.config({ cursor = { no_hardware_cursors = false } })
    hl.timer(function()
        hl.config({ cursor = { no_hardware_cursors = true } })
    end, { timeout = 1000, type = "oneshot" })
end)

-- Per-device configuration
hl.device({
    name           = "kensington-expert-wireless-tb-mouse",
    natural_scroll = false,
    sensitivity    = 0.01,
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
