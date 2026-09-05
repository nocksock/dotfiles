-- Autostart and Environment Variables

-- Environment variables
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "12")
hl.env("HYPRCURSOR_THEME", "macOS")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Render on the NVIDIA dGPU first: the HDMI port is wired to it, and having
-- it as a secondary GPU means every frame shown there is blitted across GPUs,
-- pegging Hyprland's CPU whenever the cursor moves on that monitor.
-- Trade-off: on battery the dGPU stays active and the internal panel (AMD)
-- becomes the cross-GPU output instead.
-- The symlinks are created by udev rules in nixos/hosts/blade/configuration.nix
-- (cardN numbers can swap between boots; by-path names contain colons, which
-- AQ_DRM_DEVICES uses as its separator).
hl.env("AQ_DRM_DEVICES", "/dev/dri/nvidia-card:/dev/dri/amd-card")

-- Permissions
hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")

-- Autostart
hl.on("hyprland.start", function()
    hl.exec_cmd("[workspace 1 silent] kitty")
    hl.exec_cmd("[workspace 1 silent] gtk-launch fastmail")
    hl.exec_cmd("[workspace 2 silent] flatpak run app.zen_browser.zen")

    -- Scratchpad applications
    hl.exec_cmd("[workspace special:term silent] kitty")
    hl.exec_cmd("[workspace special:term silent] kitty -e nvim ~/now")
    hl.exec_cmd("[workspace special:notes silent] kitty --class scratchpad-notes -e nvim ~/now")
    hl.exec_cmd("[workspace special:notes silent] flatpak run com.spotify.Client")

    -- Services
    hl.exec_cmd("darkman run")
    hl.exec_cmd("noctalia-shell")
    hl.exec_cmd("vicinae server")
    hl.exec_cmd("mako")
    hl.exec_cmd("hypridle")
end)
