-- Autostart and Environment Variables

-- Environment variables
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "12")
hl.env("HYPRCURSOR_THEME", "macOS")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- GDM starts this session without going through zsh, so the NixOS PATH has no
-- /usr/bin. Flatpak reuses the host PATH for nested sandboxes
-- (flatpak-spawn --sandbox), where GNOME 50's glycin image loaders run via
-- `prlimit`; without /usr/bin that lookup fails and GTK flatpaks abort on
-- their first SVG icon. /usr/bin only holds `env` on NixOS, so appending it
-- is harmless. Children of Hyprland (vicinae, keybinds) inherit this.
local path = os.getenv("PATH") or ""
if not (":" .. path .. ":"):find(":/usr/bin:", 1, true) then
    hl.env("PATH", path .. ":/usr/bin")
end

-- Render on the AMD iGPU first: the internal panel and the USB-C/DP outputs
-- are wired to it, so compositing there avoids the per-frame cross-GPU blit
-- that pegs Hyprland's CPU. The dGPU stays available via PRIME offload.
-- Trade-off: the HDMI port is wired to the NVIDIA card, so a monitor on HDMI
-- becomes the cross-GPU (blitted) output instead.
-- The symlinks are created by udev rules in nixos/hosts/blade/configuration.nix
-- (cardN numbers can swap between boots; by-path names contain colons, which
-- AQ_DRM_DEVICES uses as its separator).
hl.env("AQ_DRM_DEVICES", "/dev/dri/amd-card:/dev/dri/nvidia-card")

-- Permissions
hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")

-- Autostart
hl.on("hyprland.start", function()
    hl.exec_cmd("darkman run")
    hl.exec_cmd("noctalia")
    hl.exec_cmd("vicinae server")
    hl.exec_cmd("1password")
    hl.exec_cmd("~/.local/bin/handy --start-hidden")
end)
