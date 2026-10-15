--!nonstrict
-- Key Light panel - power toggle plus brightness and colour temperature sliders.
-- Slider moves are sent live; the service coalesces them into one PUT at a time.

local BRIGHTNESS_STEP = 5
local KELVIN_STEP = 100

local light = noctalia.state.get("light") or { reachable = false }
local isOpen = false

local function send(op, value)
  noctalia.state.set("cmd", { op = op, value = value })
end

local function section(title, detail, control)
  return ui.column({ gap = 6 }, {
    ui.row({ align = "center", gap = 8 }, {
      ui.label({ text = title, fontWeight = "medium", color = "on_surface", flexGrow = 1 }),
      ui.label({ text = detail, color = "on_surface_variant" }),
    }),
    control,
  })
end

local function render()
  if not isOpen then
    return
  end

  local status = if not light.reachable
    then noctalia.tr("ui.offline")
    elseif light.on then noctalia.tr("ui.on")
    else noctalia.tr("ui.off")

  local header = ui.row({ align = "center", gap = 8 }, {
    ui.glyph({
      name = light.reachable and light.on and "bulb-filled" or "bulb",
      size = 18,
      color = light.reachable and light.on and "primary" or "on_surface",
    }),
    ui.label({ text = noctalia.tr("ui.title"), fontSize = 16, fontWeight = "bold", flexGrow = 1 }),
    ui.label({ text = status, color = "on_surface_variant" }),
  })

  local body
  if not light.reachable then
    body = ui.label({
      text = noctalia.tr("ui.unreachable", { address = light.address or "?" }),
      color = "on_surface_variant",
      maxLines = 4,
    })
  else
    body = ui.column({ gap = 14 }, {
      ui.row({ align = "center", gap = 12 }, {
        ui.label({ text = noctalia.tr("ui.power"), fontWeight = "medium", flexGrow = 1 }),
        ui.toggle({ checked = light.on, onChange = "onPower" }),
      }),
      section(
        noctalia.tr("ui.brightness"),
        `{light.brightness}%`,
        ui.slider({ min = 0, max = 100, step = BRIGHTNESS_STEP, value = light.brightness, onChange = "onBrightness" })
      ),
      section(
        noctalia.tr("ui.temperature"),
        `{light.kelvin}K ({noctalia.tr("ui.warm_cool")})`,
        ui.slider({ min = 2900, max = 7000, step = KELVIN_STEP, value = light.kelvin, onChange = "onKelvin" })
      ),
    })
  end

  panel.render(ui.column({ gap = 14, padding = 4 }, {
    header,
    ui.column({ gap = 14, padding = 12, fill = "surface_variant/0.4", radius = 8, flexGrow = 1 }, { body }),
  }))
end

noctalia.state.watch("light", function(value)
  light = value or { reachable = false }
  render()
end)

function onOpen(_context)
  isOpen = true
  light = noctalia.state.get("light") or light
  send("refresh")
  render()
end

function onClose()
  isOpen = false
end

function onPower(value)
  local on = value == "true"
  if on ~= light.on then
    send("power", on)
  end
end

-- Sliders also report programmatic updates (a re-render snapping the polled value
-- onto the step grid). Ignore anything within half a step of the current value so
-- that never sends a PUT, which would also switch the light on.
local function moved(value, current, step)
  local v = tonumber(value)
  return v ~= nil and math.abs(v - current) > step / 2, v
end

function onBrightness(value)
  local ok, v = moved(value, light.brightness, BRIGHTNESS_STEP)
  if ok then
    send("brightness", v)
  end
end

function onKelvin(value)
  local ok, v = moved(value, light.kelvin, KELVIN_STEP)
  if ok then
    send("kelvin", v)
  end
end
