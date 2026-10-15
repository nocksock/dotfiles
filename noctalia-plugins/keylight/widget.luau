--!nonstrict
-- Key Light bar widget - thin client of the service.
--
--   Left click   toggle the light
--   Right click  open the panel
--   Scroll       warmer (up) / cooler (down)

local light = noctalia.state.get("light") or { reachable = false }

local function send(op, value)
  noctalia.state.set("cmd", { op = op, value = value })
end

local function render()
  if not light.reachable then
    barWidget.setGlyph("bulb-off")
    barWidget.setGlyphColor("outline")
    barWidget.setTooltip(noctalia.tr("ui.tooltip_offline"))
    return
  end

  barWidget.setGlyph(light.on and "bulb-filled" or "bulb")
  barWidget.setGlyphColor(light.on and "primary" or "on_surface")
  barWidget.setTooltip({
    { noctalia.tr("ui.title"), light.on and noctalia.tr("ui.on") or noctalia.tr("ui.off") },
    { noctalia.tr("ui.brightness"), `{light.brightness}%` },
    { noctalia.tr("ui.temperature"), `{light.kelvin}K` },
    { noctalia.tr("ui.scroll"), noctalia.tr("ui.scroll_hint") },
  })
end

noctalia.state.watch("light", function(value)
  light = value or { reachable = false }
  render()
end)

function update()
  noctalia.setUpdateInterval(60000)
  render()
end

function onClick()
  send("toggle")
end

function onRightClick()
  noctalia.togglePanel("nils/keylight:panel")
end

function onScroll(axis, steps)
  if axis ~= "vertical" or not light.reachable then
    return
  end
  -- steps < 0 = scroll up = warmer
  send("step", -steps)
end
