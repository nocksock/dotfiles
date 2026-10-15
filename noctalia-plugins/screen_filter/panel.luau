--!nonstrict
-- Screen filter panel - enable toggle, shader picker and one slider per shader
-- constant. Slider moves are sent live; the service coalesces the file rewrites.

local filter = noctalia.state.get("filter") or { shaders = {}, active = "", selected = "", params = {} }
local isOpen = false

local function send(op, value)
  noctalia.state.set("cmd", { op = op, value = value })
end

local function format(p)
  local span = p.max - p.min
  local decimals = if span <= 1 then 3 elseif span <= 20 then 2 else 1
  return string.format("%." .. decimals .. "f", p.value)
end

local function paramRow(p)
  local rows = {
    ui.row({ align = "center", gap = 8 }, {
      ui.label({ text = p.key, fontWeight = "medium", flexGrow = 1 }),
      ui.label({ text = format(p), color = "primary" }),
    }),
  }
  if p.description ~= "" then
    table.insert(rows, ui.label({ text = p.description, fontSize = 11, color = "on_surface_variant", maxLines = 2 }))
  end
  local step = (p.max - p.min) / 200
  table.insert(rows, ui.slider({
    min = p.min,
    max = p.max,
    step = step,
    value = p.value,
    controlSize = "sm",
    onChange = function(value)
      -- Sliders also report programmatic updates (snapping the file's value onto
      -- the step grid); only real moves may rewrite the shader file.
      local v = tonumber(value)
      if v and math.abs(v - p.value) > step / 2 then
        send("param", { key = p.key, value = v })
      end
    end,
  }))
  return ui.column({ key = `{filter.selected}:{p.key}`, gap = 4 }, rows)
end

local function render()
  if not isOpen then
    return
  end

  local on = filter.active ~= ""
  local selectedIndex = (table.find(filter.shaders, filter.selected) or 1) - 1

  local params
  if #filter.params == 0 then
    params = ui.label({ text = noctalia.tr("ui.no_params"), color = "on_surface_variant" })
  else
    local rows = {}
    for _, p in ipairs(filter.params) do
      table.insert(rows, paramRow(p))
    end
    params = ui.scroll({ key = `params:{filter.selected}`, flexGrow = 1, gap = 12 }, rows)
  end

  panel.render(ui.column({ flexGrow = 1, gap = 14, padding = 4 }, {
    ui.row({ align = "center", gap = 8 }, {
      ui.glyph({ name = "color-filter", size = 18, color = on and "primary" or "on_surface" }),
      ui.label({ text = noctalia.tr("ui.title"), fontSize = 16, fontWeight = "bold", flexGrow = 1 }),
      ui.label({ text = on and filter.active or noctalia.tr("ui.off"), color = "on_surface_variant" }),
    }),
    ui.column({ gap = 14, padding = 12, fill = "surface_variant/0.4", radius = 8, flexGrow = 1 }, {
      ui.row({ align = "center", gap = 12 }, {
        ui.label({ text = noctalia.tr("ui.enabled"), fontWeight = "medium", flexGrow = 1 }),
        ui.toggle({ checked = on, enabled = #filter.shaders > 0, onChange = "onEnabled" }),
      }),
      ui.column({ gap = 6 }, {
        ui.label({ text = noctalia.tr("ui.shader"), fontWeight = "medium" }),
        ui.select({
          options = filter.shaders,
          selectedIndex = selectedIndex,
          placeholder = noctalia.tr("ui.no_shaders"),
          enabled = #filter.shaders > 0,
          onChange = "onShader",
        }),
      }),
      params,
    }),
  }))
end

noctalia.state.watch("filter", function(value)
  if value then
    filter = value
  end
  render()
end)

function onOpen(_context)
  isOpen = true
  filter = noctalia.state.get("filter") or filter
  send("refresh") -- pick up shaders added or edited outside the panel
  render()
end

function onClose()
  isOpen = false
end

function onEnabled(value)
  local on = value == "true"
  if on ~= (filter.active ~= "") then
    send("enable", on)
  end
end

function onShader(index, _text)
  local name = filter.shaders[(tonumber(index) or 0) + 1]
  if name and name ~= filter.selected then
    send("select", name)
  end
end
