--!nonstrict
-- Submap overlay - renders the key hints of the submap passed as open context.
-- The hints file is re-read on every open, so a Hyprland reload is picked up
-- without restarting the plugin.

local function hintsFile()
  local path = noctalia.getConfig("hints_file")
  local runtimeDir = noctalia.getenv("XDG_RUNTIME_DIR") or "/tmp"
  path = string.gsub(path, "%$XDG_RUNTIME_DIR", runtimeDir)
  return noctalia.expandPath(path)
end

local function loadHints(name)
  local raw = noctalia.readFile(hintsFile())
  local all = raw and noctalia.json.decode(raw)
  if type(all) ~= "table" then
    return nil
  end
  return all[name]
end

local function keyChip(key)
  return ui.row({ paddingH = 8, paddingV = 2, radius = 6, fill = "primary/0.18", align = "center" }, {
    ui.label({ text = key, fontWeight = "bold", color = "primary", fontFamily = "Rec Mono Linear" }),
  })
end

local function hintRow(hint)
  return ui.row({ key = hint[1], gap = 10, align = "center", width = 230 }, {
    keyChip(hint[1]),
    ui.label({ text = hint[2], maxLines = 1, flexGrow = 1 }),
  })
end

local function render(name)
  local hints = loadHints(name)
  local title = (hints and hints.title) or name
  local keys = (hints and hints.keys) or {}

  -- two columns, filled top to bottom
  local half = math.ceil(#keys / 2)
  local left, right = {}, {}
  for i, hint in ipairs(keys) do
    table.insert(i <= half and left or right, hintRow(hint))
  end

  local body
  if #keys == 0 then
    body = ui.label({ text = noctalia.tr("ui.no_hints"), color = "on_surface_variant" })
  else
    body = ui.row({ gap = 24 }, {
      ui.column({ gap = 6 }, left),
      ui.column({ gap = 6 }, right),
    })
  end

  local footer = noctalia.tr("ui.escape")
  if hints and hints.footer then
    footer = hints.footer .. "  ·  " .. footer
  end

  panel.render(ui.column({ flexGrow = 1, gap = 12, padding = 6 }, {
    ui.row({ align = "center", gap = 8 }, {
      ui.glyph({ name = "keyboard", size = 18, color = "primary" }),
      ui.label({ text = title, fontSize = 16, fontWeight = "bold", flexGrow = 1 }),
    }),
    body,
    ui.spacer({ flexGrow = 1 }),
    ui.label({ text = footer, fontSize = 11, color = "on_surface_variant" }),
  }))
end

function onOpen(context)
  render(context or "")
end
