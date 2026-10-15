-- Hyprland Lua Configuration

-- Load theme first (other modules depend on it)
require("lua.theme")

-- Core configuration
require("lua.config")
require("lua.monitors")
require("lua.input")

-- Window and workspace rules
require("lua.windows")
require("lua.workspaces")

-- Keymap
require("lua.keymap")

-- Autostart (should be last)
require("lua.autostart")
