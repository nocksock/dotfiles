--!nonstrict
-- Screen filter bar widget - thin client of the service.
--
--   Left click   toggle the selected shader
--   Right click  open the panel to pick a shader and tune it

local filter = noctalia.state.get("filter") or { active = "", selected = "" }

local function render()
  local on = filter.active ~= ""
  barWidget.setGlyph("color-filter")
  barWidget.setGlyphColor(on and "primary" or "on_surface")
  barWidget.setTooltip({
    { noctalia.tr("ui.title"), on and filter.active or noctalia.tr("ui.off") },
    { noctalia.tr("ui.click"), noctalia.tr("ui.click_hint", { name = filter.selected }) },
    { noctalia.tr("ui.right_click"), noctalia.tr("ui.right_click_hint") },
  })
end

noctalia.state.watch("filter", function(value)
  filter = value or filter
  render()
end)

function update()
  noctalia.setUpdateInterval(60000)
  render()
end

function onClick()
  noctalia.state.set("cmd", { op = "toggle" })
end

function onRightClick()
  noctalia.togglePanel("nils/screen_filter:panel")
end
