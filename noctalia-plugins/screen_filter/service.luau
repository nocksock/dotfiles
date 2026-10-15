--!nonstrict
-- Screen filter service - drives the `display-filter` script.
--
-- Publishes { shaders, active, selected, params } on the "filter" channel and
-- applies commands from the widget and panel sent on the "cmd" channel. Script
-- invocations run strictly one at a time, in order. Constant edits are coalesced:
-- while a job runs, repeated slider moves only keep the latest value per constant.
-- The last applied shader is remembered in the plugin data dir.
--
-- IPC: noctalia msg plugin nils/screen_filter:service all toggle|off|set <name>|status|refresh

local STATUS_INTERVAL_MS = 5000

local filter = {
  shaders = {}, -- { "crt", "gameboy", ... }
  active = "", -- active shader name, "" = off
  selected = "", -- shader shown in the panel / used by toggle
  params = {}, -- { { key, value, min, max, description } }
}

local function publish()
  noctalia.state.set("filter", filter)
end

-- ── Remembered shader ─────────────────────────────────────────────────────────

local stateFile = (noctalia.pluginDataDir() or "/tmp") .. "/state.json"

local function lastShader()
  local raw = noctalia.readFile(stateFile)
  local saved = raw and noctalia.json.decode(raw)
  if type(saved) == "table" and type(saved.last_shader) == "string" and saved.last_shader ~= "" then
    return saved.last_shader
  end
  return noctalia.getConfig("default_shader")
end

local function remember(name)
  if name ~= lastShader() then
    noctalia.writeFile(stateFile, noctalia.json.encode({ last_shader = name }))
  end
end

-- ── Job queue: one script invocation at a time, in order ──────────────────────

local queue = {} -- { { args, onDone } }
local pendingParams = {} -- ["shader\0KEY"] = { shader, key, text }, latest value wins
local busy = false

local function script()
  return noctalia.expandPath(noctalia.getConfig("script"))
end

local pump

local function start(args, onDone)
  busy = true
  -- the plugin shows the filter state itself, so skip the script's notifications
  local argv = { "env", "DISPLAY_FILTER_QUIET=1", script() }
  for _, a in ipairs(args) do
    table.insert(argv, a)
  end
  local ok = noctalia.runAsync(argv, function(res)
    busy = false
    if res.exitCode ~= 0 then
      noctalia.log(`screen_filter: {table.concat(argv, " ")} exited {res.exitCode}: {noctalia.string.trim(res.stderr)}`)
    end
    if onDone then
      onDone(res.exitCode, res.stdout or "")
    end
    pump()
  end)
  if not ok then
    busy = false
    noctalia.log(`screen_filter: failed to launch {argv[1]}`)
  end
end

pump = function()
  if busy then
    return
  end
  local job = table.remove(queue, 1)
  if job then
    start(job[1], job[2])
    return
  end
  local id, p = next(pendingParams)
  if id then
    pendingParams[id] = nil
    start({ "param", p.shader, p.key, p.text })
  end
end

local function run(args, onDone)
  table.insert(queue, { args, onDone })
  pump()
end

-- ── Queries ───────────────────────────────────────────────────────────────────

local function decimals(min, max)
  local span = max - min
  return if span <= 1 then 3 elseif span <= 20 then 2 else 1
end

local function loadParams()
  local name = filter.selected
  if name == "" then
    filter.params = {}
    publish()
    return
  end
  run({ "params", name }, function(_code, out)
    if name ~= filter.selected then
      return -- stale
    end
    local list = {}
    for _, line in ipairs(string.split(out, "\n")) do
      if noctalia.string.trim(line) ~= "" then
        local f = string.split(line, "\t")
        local value = tonumber(f[2]) or 0
        local min = tonumber(f[3]) or 0
        local max = tonumber(f[4]) or (if value >= 0 and value <= 1 then 1 else math.max(1, value * 3))
        table.insert(list, { key = f[1], value = value, min = min, max = max, description = f[5] or "" })
      end
    end
    filter.params = list
    publish()
  end)
end

local function selectShader(name)
  filter.selected = name
  loadParams()
end

local function refreshStatus()
  run({ "status" }, function(_code, out)
    local name = noctalia.string.trim(out)
    local active = if name == "off" then "" else name
    local changed = active ~= filter.active
    filter.active = active
    if active ~= "" and active ~= filter.selected then
      selectShader(active)
    end
    if changed then
      publish()
    end
  end)
end

local function refresh()
  run({ "list" }, function(_code, out)
    local shaders = {}
    for _, line in ipairs(string.split(out, "\n")) do
      line = noctalia.string.trim(line)
      if line ~= "" then
        table.insert(shaders, line)
      end
    end
    filter.shaders = shaders
    if filter.selected == "" or not table.find(shaders, filter.selected) then
      local last = lastShader()
      selectShader(if table.find(shaders, last) then last else shaders[1] or "")
    else
      publish()
    end
  end)
  refreshStatus()
end

-- ── Actions ───────────────────────────────────────────────────────────────────

local function apply(name)
  if not name or name == "" then
    return
  end
  remember(name)
  run({ "set", name }, refreshStatus)
end

local function off()
  run({ "off" }, refreshStatus)
end

local function toggle()
  if filter.active ~= "" then
    off()
  else
    apply(if filter.selected ~= "" then filter.selected else lastShader())
  end
end

local function setEnabled(on)
  if on then
    apply(filter.selected)
  else
    off()
  end
end

local function choose(name)
  if name == filter.selected or not table.find(filter.shaders, name) then
    return
  end
  selectShader(name)
  if filter.active ~= "" then
    apply(name)
  end
end

-- Rewrite one constant in the selected shader; the script re-applies the shader
-- if it is active.
local function setParam(key, value)
  for _, p in ipairs(filter.params) do
    if p.key == key then
      local text = string.format("%." .. decimals(p.min, p.max) .. "f", tonumber(value) or p.value)
      p.value = tonumber(text)
      pendingParams[filter.selected .. "\0" .. key] = { shader = filter.selected, key = key, text = text }
      publish() -- keep the panel's sliders in sync so they don't snap back
      pump()
      return
    end
  end
end

local commands = {
  toggle = toggle,
  enable = setEnabled,
  select = choose,
  param = function(value)
    if type(value) == "table" then
      setParam(value.key, value.value)
    end
  end,
  refresh = refresh,
}

noctalia.state.watch("cmd", function(cmd)
  local fn = type(cmd) == "table" and commands[cmd.op]
  if fn then
    fn(cmd.value)
  else
    noctalia.log(`screen_filter: unknown command {noctalia.json.encode(cmd)}`)
  end
end)

noctalia.setUpdateInterval(STATUS_INTERVAL_MS)

function update()
  if not busy and #queue == 0 then
    refreshStatus()
  end
end

function onIpc(event, payload)
  if event == "toggle" then
    toggle()
  elseif event == "off" then
    off()
  elseif event == "set" then
    if payload and payload ~= "" then
      selectShader(payload)
      apply(payload)
    end
  elseif event == "refresh" then
    refresh()
  elseif event == "status" then
    noctalia.notify(noctalia.tr("ui.title"), if filter.active ~= "" then filter.active else noctalia.tr("ui.off"))
  end
end

publish()
refresh()
