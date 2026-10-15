--!nonstrict
-- Key Light service - the headless [[service]] entry that owns all HTTP traffic.
--
-- Publishes the light's state on the "light" channel and applies commands that
-- the widget and panel send on the "cmd" channel. One request is in flight at a
-- time; changes made while one is running collapse into the latest desired state
-- (so dragging a slider does not queue up dozens of PUTs). noctalia.http has no
-- per-request timeout, so update() acts as a watchdog and abandons requests that
-- take longer than REQUEST_TIMEOUT_MS.
--
-- IPC: noctalia msg plugin nils/keylight:service all toggle|on|off|refresh|status

-- Elgato temperature scale in mireds: 143 (~7000K cool) … 344 (~2900K warm)
local MIREDS_MIN = 143
local MIREDS_MAX = 344
local KELVIN_MIN = 2900
local KELVIN_MAX = 7000
local MIREDS_STEP = 20 -- per scroll detent
local REQUEST_TIMEOUT_MS = 2000

local light = {
  reachable = false,
  on = false,
  brightness = 20,
  mireds = 250,
}

local seq = 0
local inflight = nil -- { id, startedMs }
local pending = nil -- desired { on, brightness, mireds } waiting to be PUT
local lastPollMs = 0

local function apiUrl()
  return `http://{noctalia.getConfig("light_ip")}:{noctalia.getConfig("light_port")}/elgato/lights`
end

local function publish()
  noctalia.state.set("light", {
    reachable = light.reachable,
    on = light.on,
    brightness = light.brightness,
    mireds = light.mireds,
    kelvin = math.round(1000000 / light.mireds),
    address = noctalia.getConfig("light_ip"),
  })
end

local function applyResponse(body)
  local data = noctalia.json.decode(body)
  local l = data and data.lights and data.lights[1]
  if type(l) ~= "table" then
    noctalia.log(`keylight: unexpected response: {body}`)
    light.reachable = false
    return
  end
  light.on = l.on == 1
  light.brightness = l.brightness or light.brightness
  light.mireds = l.temperature or light.mireds
  light.reachable = true
end

local pump

local function request(method, body)
  seq += 1
  local id = seq
  inflight = { id = id, startedMs = noctalia.nowMs() }

  local req = { url = apiUrl(), method = method }
  if body ~= nil then
    req.body = noctalia.json.encode(body)
    req.headers = { "Content-Type: application/json" }
  end

  noctalia.http(req, function(res)
    if inflight == nil or inflight.id ~= id then
      return -- abandoned by the watchdog or a settings change
    end
    inflight = nil
    if res.ok and res.status == 200 then
      -- A newer local change is queued: keep the optimistic values until it lands.
      if pending == nil then
        applyResponse(res.body)
      end
    else
      light.reachable = false
    end
    publish()
    pump()
  end)
end

pump = function()
  if inflight ~= nil or pending == nil then
    return
  end
  local p = pending
  pending = nil
  request("PUT", {
    numberOfLights = 1,
    lights = { { on = p.on and 1 or 0, brightness = p.brightness, temperature = p.mireds } },
  })
end

local function refresh()
  lastPollMs = noctalia.nowMs()
  if inflight == nil and pending == nil then
    request("GET")
  end
end

-- Optimistic update: apply locally right away so the UI doesn't snap back to
-- stale values while the PUT round-trips; the response confirms it.
local function put(on, brightness, mireds)
  if not light.reachable then
    return
  end
  light.on = on
  light.brightness = math.clamp(math.round(brightness), 0, 100)
  light.mireds = math.clamp(math.round(mireds), MIREDS_MIN, MIREDS_MAX)
  pending = { on = light.on, brightness = light.brightness, mireds = light.mireds }
  publish()
  pump()
end

local function kelvinToMireds(k)
  return math.round(1000000 / math.clamp(k, KELVIN_MIN, KELVIN_MAX))
end

local commands = {
  toggle = function()
    put(not light.on, light.brightness, light.mireds)
  end,
  power = function(value)
    put(value == true, light.brightness, light.mireds)
  end,
  brightness = function(value)
    put(true, tonumber(value) or light.brightness, light.mireds)
  end,
  kelvin = function(value)
    put(true, light.brightness, kelvinToMireds(tonumber(value) or 5000))
  end,
  -- +1 = warmer (more mireds), -1 = cooler
  step = function(value)
    put(light.on, light.brightness, light.mireds + (tonumber(value) or 0) * MIREDS_STEP)
  end,
  refresh = refresh,
}

noctalia.state.watch("cmd", function(cmd)
  local fn = type(cmd) == "table" and commands[cmd.op]
  if fn then
    fn(cmd.value)
  else
    noctalia.log(`keylight: unknown command {noctalia.json.encode(cmd)}`)
  end
end)

noctalia.setUpdateInterval(250)

function update()
  local now = noctalia.nowMs()
  if inflight ~= nil and now - inflight.startedMs > REQUEST_TIMEOUT_MS then
    inflight = nil
    if light.reachable then
      light.reachable = false
      publish()
    end
    pump()
  end
  if now - lastPollMs >= noctalia.getConfig("poll_interval") then
    refresh()
  end
end

function onConfigChanged()
  inflight = nil
  pending = nil
  light.reachable = false
  publish()
  refresh()
end

function onIpc(event, _payload)
  if event == "toggle" then
    commands.toggle()
  elseif event == "on" or event == "off" then
    commands.power(event == "on")
  elseif event == "refresh" then
    refresh()
  elseif event == "status" then
    local body = if light.reachable
      then `{light.on and "on" or "off"}, {light.brightness}%, {math.round(1000000 / light.mireds)}K`
      else "offline"
    noctalia.notify("Key Light", body)
  end
end

publish()
refresh()
