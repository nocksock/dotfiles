-- Keybindings (overview in ../overview.md)
-- keynames https://github.com/xkbcommon/libxkbcommon/blob/master/include/xkbcommon/xkbcommon-keysyms.h

local monitors = require("lua.monitors")

-- vim keys and arrows to directions
local vim_directions = { H = "left", J = "down", K = "up", L = "right" }
local arrow_directions = { Left = "left", Down = "down", Up = "up", Right = "right" }

-- Helpers {{{

local notify = function(text)
    hl.notification.create({ timeout = 3000, text = text })
end

local noctalia = function(command)
    return hl.dsp.exec_cmd("noctalia msg " .. command)
end

-- Noctalia's SUPER + Tab window switcher is open
local switcher_open = function()
    return #hl.get_layers({ namespace = "noctalia-window-switcher" }) > 0
end

-- Set the tiled layout of the active (special) workspace
local set_workspace_layout = function(layout)
    local workspace = hl.get_active_special_workspace() or hl.get_active_workspace()
    if not workspace then return end

    if workspace.special then
        hl.workspace_rule({ workspace = tostring(workspace.name), layout = layout })
    else
        hl.workspace_rule({ workspace = "name:" .. tostring(workspace.name), layout = layout })
    end
end

-- Select tab N like browsers, 0 is always the last tab (index 0 means last)
local focus_tab = function(i)
    local window = hl.get_active_window()
    if not window or not window.group or i > window.group.size then return end
    hl.dispatch(hl.dsp.group.active({ index = i }))
end

-- Toggle the Dell monitor between workspaces 1 and 2, keeping focus where it was
local toggle_aside = function()
    if not monitors.is_connected(monitors.DELL) then return end

    local previous = hl.get_active_workspace()
    local dell = hl.get_monitor("desc:" .. monitors.DELL)
    hl.dispatch(hl.dsp.focus({ workspace = "s1", monitor = dell }))
    local workspace = hl.get_active_workspace(dell)

    if workspace == nil then
        notify("No active workspace on Dell monitor")
        return
    end

    if not previous then
        notify("No active workspace on current monitor")
        return
    end

    if workspace.name == "2" then
        hl.dispatch(hl.dsp.focus({ workspace = 1 }))
    else
        hl.dispatch(hl.dsp.focus({ workspace = 2 }))
    end

    if not (previous.name == "2" or previous.name == "1") then
        hl.dispatch(hl.dsp.focus({ workspace = previous.name }))
    end
end

-- Pseudo-tile the active window at a comfortable size (SUPER + C)
local comfortable_pseudo = function()
    hl.dispatch(hl.dsp.window.pseudo({ action = "set" }))
    hl.dispatch(hl.dsp.window.resize({ x = "1536", y = "1080" }))
    hl.dispatch(hl.dsp.window.center())
end

-- Toggle a special workspace; if it has no windows, start a kitty in ~/dotfiles
-- there and pseudo-tile it like SUPER + P, SUPER + C would
local toggle_special_term = function(name)
    local workspace = hl.get_workspace("special:" .. name)
    hl.dispatch(hl.dsp.workspace.toggle_special(name))
    if workspace and workspace.windows > 0 then return end

    local subscription
    subscription = hl.on("window.open", function(window)
        if window.class ~= "kitty" then return end
        subscription:remove()
        hl.dispatch(hl.dsp.focus({ window = "address:" .. window.address }))
        comfortable_pseudo()
    end)
    hl.dispatch(hl.dsp.exec_cmd("kitty --directory ~/dotfiles"))
end

-- Cursor zoom, never below 1 (`hyprctl keyword` doesn't work with the Lua config)
local zoom_by = function(factor)
    local zoom = hl.get_config("cursor.zoom_factor") * factor
    hl.config({ cursor = { zoom_factor = math.max(1, zoom) } })
end

-- Key hints for the Noctalia submap overlay (see "Submap overlay" below).
-- Inside a submap, bind(key, label, action) binds and records the hint in one go
-- (no label, no hint). Keys bound in loops get one shared hint(keys, label).
local submap_hints = {}
local submap_binder = function(name, title, footer)
    local hints = { title = title, keys = {}, footer = footer }
    submap_hints[name] = hints

    local hint = function(keys, label)
        table.insert(hints.keys, { keys, label })
    end
    local bind = function(key, label, action)
        hl.bind(key, action)
        if label then hint((key:lower():gsub(" %+ ", " ")), label) end
    end
    return bind, hint
end

-- }}}

-- Apps and launchers {{{

hl.bind("SUPER + Return", hl.dsp.exec_cmd("kitty"))
hl.bind("SUPER + Space", hl.dsp.exec_cmd("vicinae toggle"))
hl.bind("SUPER + SHIFT + Space", hl.dsp.exec_cmd("fuzzel"))
hl.bind("SUPER + CTRL + Space", hl.dsp.exec_cmd("vicinae vicinae://extensions/vicinae/core/search-emojis"))
hl.bind("SUPER + ALT + C", hl.dsp.exec_cmd("vicinae vicinae://extensions/vicinae/clipboard/history"))
hl.bind("SUPER + D", hl.dsp.exec_cmd("~/.local/bin/nox-menu"))
hl.bind("SUPER + Backslash", hl.dsp.exec_cmd("1password"))
hl.bind("SUPER + CTRL + D", hl.dsp.exec_cmd("kitty lazydocker"))
-- Beans TUI for ~/projects/studio: close if focused, else focus or spawn
hl.bind("SUPER + B", function()
    local active = hl.get_active_window()
    if active and active.class == "float.beans" then
        return hl.dispatch(hl.dsp.window.close())
    end
    for _, w in ipairs(hl.get_windows()) do
        if w.class == "float.beans" then
            return hl.dispatch(hl.dsp.focus({ window = "address:" .. w.address }))
        end
    end
    hl.dispatch(hl.dsp.exec_cmd("kitty -o confirm_os_window_close=0 --class float.beans --directory ~/projects/studio ~/go/bin/beans tui"))
end)
hl.bind("SUPER + CTRL + M", hl.dsp.exec_cmd("kitty --class float.md -e wiremix"))
hl.bind("SUPER + SHIFT + Comma", hl.dsp.exec_cmd("~/.local/bin/handy --toggle-transcription"))
hl.bind("SUPER + Delete", noctalia("notification-clear-active"))

-- Notes
hl.bind("SUPER + N", hl.dsp.exec_cmd("~/.local/bin/nox-menu ~/dotfiles/nox-menu/dot-local/share/nox-menu/notes"))
hl.bind("SUPER + CTRL + N", hl.dsp.exec_cmd("~/.local/bin/nox-menu ~/dotfiles/nox-menu/dot-local/share/nox-menu/notes '!!'"))
hl.bind("SUPER + SHIFT + N", hl.dsp.exec_cmd("kitty -1 -e vim ~/now"))

-- }}}

-- Focus and move {{{

hl.bind("SUPER + Q", hl.dsp.window.close())

-- While the window switcher is open SUPER + HJKL would swallow the keys, so
-- forward them to it as arrow keys, which move its selection.
local arrow_keys = { left = "Left", down = "Down", up = "Up", right = "Right" }
for key, direction in pairs(vim_directions) do
    hl.bind("SUPER + " .. key, function()
        if switcher_open() then
            hl.dispatch(hl.dsp.send_shortcut({ mods = "", key = arrow_keys[direction] }))
        else
            hl.dispatch(hl.dsp.focus({ direction = direction }))
        end
    end)
    hl.bind("SUPER + CTRL + " .. key, hl.dsp.window.move({ direction = direction }))
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.focus({ monitor = direction }))
    hl.bind("SUPER + SHIFT + CTRL + " .. key, hl.dsp.window.move({ monitor = direction }))
end

-- With cursor keys (usually when I use one of my split keyboards)
for key, direction in pairs(arrow_directions) do
    hl.bind("SUPER + " .. key, hl.dsp.focus({ direction = direction }))
end

-- }}}

-- Window state {{{

hl.bind("SUPER + F", hl.dsp.window.fullscreen({ mode = 1 }))
hl.bind("SUPER + SHIFT + F", hl.dsp.window.fullscreen_state({ internal = 3, client = 0 }))

hl.bind("SUPER + V", function()
    hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
    hl.dispatch(hl.dsp.window.resize({ x = "1200", y = "960" }))
end)

hl.bind("SUPER + M", function()
    hl.dispatch(hl.dsp.window.float({ action = "set" }))
    hl.dispatch(hl.dsp.window.resize({ x = "1536", y = "1080" }))
    hl.dispatch(hl.dsp.window.center())
end)

hl.bind("SUPER + P", hl.dsp.window.pseudo())

-- comfortable size for pseudo-tiling
hl.bind("SUPER + C", comfortable_pseudo)

-- Resize
-- TODO: hl.dsp.window.resize requires both x and y as valid resize values
local resize_unit = 100
hl.bind("SUPER + Minus", hl.dsp.window.resize({ x = -resize_unit, y = 0, relative = true }))
hl.bind("SUPER + Equal", hl.dsp.window.resize({ x = resize_unit, y = 0, relative = true }))
hl.bind("SUPER + SHIFT + Minus", hl.dsp.window.resize({ x = 0, y = -resize_unit, relative = true }))
hl.bind("SUPER + SHIFT + Equal", hl.dsp.window.resize({ x = 0, y = resize_unit, relative = true }))

-- }}}

-- Tiling and layout {{{

hl.bind("SUPER + R", hl.dsp.layout("togglesplit"))
hl.bind("SUPER + CTRL + R", hl.dsp.layout("splitratio 1.0 exact"))

-- Rebalance: reset every split on the current workspace to 1:1.
-- Dwindle's splitratio only touches the focused window's parent node, so we
-- visit each tiled window. A node whose two children are both containers (e.g.
-- the root of a 2x2 grid) has no window to reach it from and keeps its ratio.
hl.bind("SUPER + Apostrophe", function()
    local ws = hl.get_active_workspace()
    local active = hl.get_active_window()
    if not ws or not active or active.fullscreen ~= 0 then return end

    local windows = hl.get_windows({ workspace = ws, floating = false })
    if #windows < 2 then return end

    for _, w in ipairs(windows) do
        hl.dispatch(hl.dsp.focus({ window = "address:" .. w.address }))
        pcall(hl.dispatch, hl.dsp.layout("splitratio 1.0 exact"))
    end
    hl.dispatch(hl.dsp.focus({ window = "address:" .. active.address }))
end)

-- Cycle the workspace layout
hl.bind("SUPER + CTRL + Tab", function()
    local layouts = { "scrolling", "dwindle", "master", "monocle" }
    local workspace = hl.get_active_special_workspace() or hl.get_active_workspace()
    if not workspace then return end

    local next_layout = "dwindle"
    for i, layout in ipairs(layouts) do
        if layout == workspace.tiled_layout then
            next_layout = layouts[(i % #layouts) + 1]
            break
        end
    end

    notify("Switching workspace " .. tostring(workspace.name) .. " to layout: " .. next_layout)
    set_workspace_layout(next_layout)
end)

hl.bind("SUPER + O", hl.dsp.submap("layout"))

hl.define_submap("layout", "reset", function()
    local bind, hint = submap_binder("layout", "Layout")
    bind("1", "no gaps", function()
        hl.config({ general = { gaps_in = 0, gaps_out = 0 } })
    end)
    bind("F", "fake fullscreen", hl.dsp.window.fullscreen_state({ internal = -1, client = 2 }))
    hint("h j k l", "preselect split")
    bind("H", nil, hl.dsp.layout("preselect l"))
    bind("J", nil, hl.dsp.layout("preselect b"))
    bind("K", nil, hl.dsp.layout("preselect u"))
    bind("L", nil, hl.dsp.layout("preselect r"))
    bind("M", "master layout", function() set_workspace_layout("master") end)
    bind("S", "swap split", hl.dsp.layout("swapsplit"))
    bind("X", "pin", hl.dsp.window.pin({ action = "toggle" }))
    bind("Escape", nil, hl.dsp.submap("reset"))
end)
-- }}}

-- Groups (tabs) {{{

hl.bind("SUPER + SHIFT + G", hl.dsp.group.toggle())
hl.bind("SUPER + SHIFT + O", hl.dsp.window.move({ out_of_group = true }))

-- cycle and reorder tabs, mirrors SUPER + [ ] for workspaces
hl.bind("SUPER + SHIFT + BracketLeft", hl.dsp.group.prev())
hl.bind("SUPER + SHIFT + BracketRight", hl.dsp.group.next())

hl.bind("SUPER + BracketLeft", hl.dsp.focus({workspace= "-1"}))
hl.bind("SUPER + BracketRight", hl.dsp.focus({workspace= "+1"}))

-- same on the paren keys
hl.bind("SUPER + SHIFT + 9", hl.dsp.group.prev())
hl.bind("SUPER + SHIFT + 0", hl.dsp.group.next())
hl.bind("SUPER + CTRL + BracketLeft", hl.dsp.group.move_window({ forward = false }))
hl.bind("SUPER + CTRL + BracketRight", hl.dsp.group.move_window({ forward = true }))

for i = 1, 8 do
    hl.bind("SUPER + SHIFT + " .. i, function() focus_tab(i) end)
end

-- SUPER + SHIFT + HJKL stays on monitor focus, so joining a neighbour's group
-- goes through a one-shot submap: SUPER + SHIFT + I, then a direction.
hl.bind("SUPER + SHIFT + I", hl.dsp.submap("group_into"))

hl.define_submap("group_into", "reset", function()
    local bind, hint = submap_binder("group_into", "Move into group")
    hint("h j k l", "group in that direction")
    for key, direction in pairs(vim_directions) do
        bind(key, nil, hl.dsp.window.move({ into_or_create_group = direction }))
    end
    bind("Escape", nil, hl.dsp.submap("reset"))
end)

hl.bind("SUPER + G", hl.dsp.submap("groups"))

hl.define_submap("groups", "reset", function()
    local bind, hint = submap_binder("groups", "Groups")
    hint("0-9", "tab (0 = last)")
    for i = 0, 9 do
        bind(tostring(i), nil, function() focus_tab(i) end)
    end
    bind("CTRL + H", "into left group", hl.dsp.window.move({ into_or_create_group = "left" }))
    bind("CTRL + L", "into right group", hl.dsp.window.move({ into_or_create_group = "right" }))
    bind("T", "toggle group", hl.dsp.group.toggle())
    bind("X", "lock group", hl.dsp.group.lock_active({ action = "toggle" }))
    bind("Escape", nil, hl.dsp.submap("reset"))
end)

-- }}}

-- Workspaces {{{

-- SUPER + N on the active workspace goes back to the previous one
local previous_workspace = ""
for i = 1, 9 do
    hl.bind("SUPER + " .. i, function()
        local active_workspace = hl.get_active_workspace().name
        local next_workspace = i

        if active_workspace == tostring(i) then
            next_workspace = previous_workspace
        end

        hl.dispatch(hl.dsp.focus({ workspace = next_workspace }))
        previous_workspace = active_workspace
    end)
    hl.bind("SUPER + CTRL + " .. i, hl.dsp.window.move({ workspace = i }))
end

-- hl.bind("SUPER + BracketLeft", hl.dsp.focus({ workspace = "-1" }))
-- hl.bind("SUPER + BracketRight", hl.dsp.focus({ workspace = "+1" }))
hl.bind("SUPER + Escape", toggle_aside) -- same location on the k6

-- Special workspaces
hl.bind("SUPER + Semicolon", hl.dsp.workspace.toggle_special("term"))
hl.bind("SUPER + Comma", function() toggle_special_term("term") end)
hl.bind("SUPER + CTRL + Comma", hl.dsp.window.move({ workspace = "special:term", silent = true }))

hl.bind("SUPER + Period", hl.dsp.workspace.toggle_special("notes"))
hl.bind("SUPER + CTRL + Period", hl.dsp.window.move({ workspace = "special:notes" }))

hl.bind("SUPER + BackSpace", hl.dsp.workspace.toggle_special("hidden"))
hl.bind("SUPER + CTRL + Delete", hl.dsp.window.move({ workspace = "special:hidden", silent = true }))

-- }}}

-- Window switchers {{{

-- Recent window switcher. Pressing it again while open cycles; releasing SUPER
-- picks the selection (Noctalia watches the release itself).
hl.bind("SUPER + Tab", noctalia("window-switcher hold"))

hl.bind("SUPER + Grave", function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.bring_to_top())
end)

-- searchable variant in fuzzel
hl.bind("SUPER + SHIFT + Slash", hl.dsp.exec_cmd("~/.local/bin/window-switcher"))

-- searchable keybind overview (from ../overview.md)
hl.bind("SUPER + Slash", hl.dsp.exec_cmd("~/.local/bin/keybinds"))

-- }}}

-- Screenshots and screen {{{

-- Through Noctalia (~/.local/bin/noctalia-screenshot): always copied; plain opens
-- it in Noctalia's annotation editor, CTRL only copies, ALT also saves to
-- ~/Pictures/screenshots.
local screenshot = function(mode, target)
    return hl.dsp.exec_cmd("~/.local/bin/noctalia-screenshot " .. mode .. " " .. target)
end

-- Screen recording through Noctalia's screen_recorder plugin (gpu-screen-recorder,
-- saved to ~/Videos/Recordings). Toggles, so the same key stops any recording.
-- The submap overlay is closed first so it doesn't end up in the first frames.
local record = function(source)
    return hl.dsp.exec_cmd("noctalia msg panel-close nils/submap:panel; "
        .. "noctalia msg plugin noctalia/screen_recorder:service all toggle " .. source)
end

hl.bind("SUPER + S", hl.dsp.submap("screenshots"))

hl.define_submap("screenshots", "reset", function()
    local bind, hint = submap_binder("screenshots", "Screenshot", "plain edit  ·  ctrl copy  ·  alt copy + save")
    -- w: monitor (the workspace you see), s: selection, a: all monitors
    -- 4/5: selection/monitor, like macOS CMD + SHIFT + 4/5
    hint("w  5", "monitor")
    hint("s  4", "region")
    hint("a", "all monitors")
    for key, target in pairs({ W = "monitor", S = "region", A = "all", ["4"] = "region", ["5"] = "monitor" }) do
        bind(key, nil, screenshot("edit", target))
        bind("CTRL + " .. key, nil, screenshot("copy", target))
        bind("ALT + " .. key, nil, screenshot("save", target))
    end
    bind("R", "record region (again: stop)", record("region"))
    bind("SHIFT + R", "record monitor (again: stop)", record("focused"))
    bind("Escape", nil, hl.dsp.submap("reset"))
end)

hl.bind("Print", screenshot("copy", "region"))
hl.bind("CTRL + Print", screenshot("copy", "all"))
hl.bind("ALT + Print", screenshot("copy", "monitor"))

-- Mirror the focused monitor
hl.bind("SUPER + SHIFT + P", hl.dsp.exec_cmd([[sh -c 'wl-mirror $(hyprctl -j monitors | jq -r ".[] | select(.focused == true) | .name")']]))

-- }}}

-- Media, brightness, keyboard backlight {{{

-- Through Noctalia so it shows its OSD
hl.bind("XF86AudioRaiseVolume", noctalia("volume-up 10"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", noctalia("volume-down 10"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", noctalia("volume-mute"), { locked = true })
hl.bind("XF86AudioMicMute", noctalia("mic-mute"), { locked = true })

hl.bind("XF86AudioNext", noctalia("media next"), { locked = true })
hl.bind("XF86AudioPause", noctalia("media toggle"), { locked = true })
hl.bind("XF86AudioPlay", noctalia("media toggle"), { locked = true })
hl.bind("XF86AudioPrev", noctalia("media previous"), { locked = true })

hl.bind("XF86MonBrightnessUp", noctalia("brightness-up 10"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", noctalia("brightness-down 10"), { locked = true, repeating = true })
hl.bind("SUPER + F8", noctalia("brightness-set 10"))
hl.bind("SUPER + F9", noctalia("brightness-set 50"))

-- Keyboard backlight (openrazer sysfs via ~/.local/bin/kbd-light).
-- The Fn keys appear to be handled by the keyboard firmware already; if they
-- turn out not to be, uncomment the XF86 binds.
hl.bind("SUPER + F10", hl.dsp.exec_cmd("kbd-light toggle"), { locked = true })
hl.bind("SUPER + F11", hl.dsp.exec_cmd("kbd-light down"), { locked = true, repeating = true })
hl.bind("SUPER + F12", hl.dsp.exec_cmd("kbd-light up"), { locked = true, repeating = true })
-- hl.bind("XF86KbdBrightnessDown", hl.dsp.exec_cmd("kbd-light down"), { locked = true, repeating = true })
-- hl.bind("XF86KbdBrightnessUp", hl.dsp.exec_cmd("kbd-light up"), { locked = true, repeating = true })

-- }}}

-- Power and session {{{

hl.bind("SUPER + SHIFT + Delete", noctalia("session lock"))
hl.bind("SUPER + SHIFT + Escape", hl.dsp.dpms("off"))
hl.bind("SUPER + SHIFT + E", hl.dsp.exec_cmd(
    [[sh -c 'printf "no\nyes" | fuzzel --dmenu --prompt "exit hyprland? " | grep -qx yes && hyprctl dispatch "hl.dsp.exit()"']]))
hl.bind("CTRL + ALT + Delete", hl.dsp.exit())

-- Lock on any lid event.
hl.bind("switch:Lid Switch", noctalia("session lock"), { locked = true })
-- Toggle the laptop panel so docking with the lid shut keeps the externals
-- working: closed (switch on) -> disable eDP-2; open (switch off) -> restore it.
-- desc-based via the monitors module so it follows the panel, not a connector name.
-- Restores the same rule as monitors.lua.
--
-- Only disable the panel when an external is attached. Without one, logind
-- suspends on lid close and the "lid opened" event arrives mid-resume, where
-- Hyprland can miss it -> panel stays disabled, no outputs, black screen.
local laptop_desc = "desc:" .. monitors.LAPTOP
local has_external = function()
    for _, m in ipairs(hl.get_monitors()) do
        if not m.description:find(monitors.LAPTOP, 1, true) then return true end
    end
    return false
end
hl.bind("switch:on:Lid Switch", function()
    if not has_external() then return end
    hl.monitor({ output = laptop_desc, disabled = true })
end, { locked = true })
hl.bind("switch:off:Lid Switch", function()
    hl.monitor({ output = laptop_desc, mode = "preferred", position = "3440x900", scale = 1.8 })
end, { locked = true })

-- }}}

-- Mouse and zoom {{{

hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

hl.bind("SUPER + mouse_down", function() zoom_by(1.1) end)
hl.bind("SUPER + mouse_up", function() zoom_by(0.9) end)
hl.bind("SUPER + CTRL + Equal", function() zoom_by(1.1) end, { repeating = true })
hl.bind("SUPER + CTRL + Minus", function() zoom_by(0.9) end, { repeating = true })
hl.bind("SUPER + CTRL + 0", function() hl.config({ cursor = { zoom_factor = 1 } }) end)

-- }}}

-- Submap overlay {{{

-- Noctalia shows the active submap's keys (plugin noctalia-plugins/submap). The
-- hints from submap_binder go to a JSON file the panel reads on every open.

local to_json
to_json = function(value)
    if type(value) == "string" then
        return '"' .. value:gsub('[%c"\\]', function(c) return string.format("\\u%04x", c:byte()) end) .. '"'
    elseif type(value) == "table" then
        local parts = {}
        if #value > 0 then
            for _, item in ipairs(value) do table.insert(parts, to_json(item)) end
            return "[" .. table.concat(parts, ",") .. "]"
        end
        for k, v in pairs(value) do table.insert(parts, to_json(tostring(k)) .. ":" .. to_json(v)) end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    return tostring(value)
end

local hints_file = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/hypr-submap-hints.json"
local file = io.open(hints_file, "w")
if file then
    file:write(to_json(submap_hints))
    file:close()
end

-- the event passes the new submap name, "" on reset
hl.on("keybinds.submap", function(name)
    if name == "" then
        hl.dispatch(noctalia("panel-close nils/submap:panel"))
    elseif submap_hints[name] then
        hl.dispatch(noctalia("panel-open nils/submap:panel " .. name))
    end
end)

-- }}}

-- vim: foldmethod=marker
