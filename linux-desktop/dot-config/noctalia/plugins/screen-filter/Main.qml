import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons

// Screen Filter: drives the `display-filter` nox-menu script, which owns all
// the Hyprland-specific logic (screen_shader option, damage tracking for
// time-based shaders, rewriting constants in the .frag files).
Item {
  id: root

  property var pluginApi: null

  readonly property string script: Quickshell.env("HOME") + "/.local/share/nox-menu/display-filter"

  // ── State ───────────────────────────────────────────────────────────────
  property var shaders: []          // ["crt", "gameboy", ...]
  property string active: ""        // active shader name, "" = off
  readonly property bool isOn: active !== ""
  property string selected: ""      // shader shown in the panel
  property var params: []           // [{ key, value, min, max, description }]
  property bool busy: false

  function _setting(key, fallback) {
    return pluginApi?.pluginSettings?.[key] ?? pluginApi?.manifest?.metadata?.defaultSettings?.[key] ?? fallback;
  }

  // ── Process queue: one job at a time, in order ───────────────────────────
  property var _queue: []

  function _run(cmd, onDone) {
    _queue.push({ cmd: cmd, onDone: onDone });
    _pump();
  }

  function _pump() {
    if (runner.running || _queue.length === 0)
      return;
    var job = _queue[0];
    runner.currentJob = job;
    runner.exited_ = false;
    runner.streamDone = false;
    runner.exitCode = 0;
    runner.command = job.cmd;
    runner.running = true;
  }

  // A job is complete only when the process has exited AND its stdout stream
  // has been fully collected; either can happen first.
  function _jobFinished() {
    if (!runner.exited_ || !runner.streamDone)
      return;
    var job = runner.currentJob;
    runner.currentJob = null;
    _queue.shift();
    if (runner.exitCode !== 0)
      console.warn("screen-filter: " + JSON.stringify(job.cmd) + " exited " + runner.exitCode + " " + String(runner.stderr.text || "").trim());
    if (job && job.onDone)
      job.onDone(runner.exitCode, String(runner.stdout.text || ""), String(runner.stderr.text || ""));
    _pump();
  }

  Process {
    id: runner
    property var currentJob: null
    property bool exited_: false
    property bool streamDone: false
    property int exitCode: 0
    stdout: StdioCollector {
      onStreamFinished: {
        runner.streamDone = true;
        root._jobFinished();
      }
    }
    stderr: StdioCollector {}
    onExited: function (code, status) {
      runner.exitCode = code;
      runner.exited_ = true;
      root._jobFinished();
    }
  }

  // ── Queries ──────────────────────────────────────────────────────────────
  function refresh() {
    _run([script, "list"], function (code, out) {
      root.shaders = out.trim().split("\n").filter(s => s.length > 0);
      if (root.selected === "" || root.shaders.indexOf(root.selected) < 0) {
        var last = _setting("lastShader", "");
        root.selected = root.shaders.indexOf(last) >= 0 ? last : (root.shaders[0] ?? "");
      }
      root.loadParams();
    });
    refreshStatus();
  }

  function refreshStatus() {
    _run([script, "status"], function (code, out) {
      var name = out.trim();
      root.active = (name === "off" || name === "") ? "" : name;
      if (root.active !== "" && root.active !== root.selected) {
        root.selected = root.active;
        root.loadParams();
      }
    });
  }

  function loadParams() {
    if (selected === "") {
      params = [];
      return;
    }
    var name = selected;
    _run([script, "params", name], function (code, out) {
      if (name !== root.selected)
        return; // stale
      var list = [];
      out.split("\n").forEach(function (line) {
        if (line.trim() === "")
          return;
        var f = line.split("\t");
        var value = parseFloat(f[1]);
        var min = f[2] !== "" ? parseFloat(f[2]) : (value >= 0 && value <= 1 ? 0 : 0);
        var max = f[3] !== "" ? parseFloat(f[3]) : (value >= 0 && value <= 1 ? 1 : Math.max(1, value * 3));
        list.push({ key: f[0], value: value, min: min, max: max, description: f[4] ?? "" });
      });
      root.params = list;
    });
  }

  // ── Actions ──────────────────────────────────────────────────────────────
  function select(name) {
    if (name === selected)
      return;
    selected = name;
    loadParams();
    if (isOn)
      apply(name);
  }

  function apply(name) {
    if (!name)
      return;
    _remember(name);
    _run([script, "set", name], function () { root.refreshStatus(); });
  }

  function off() {
    _run([script, "off"], function () { root.refreshStatus(); });
  }

  function toggle() {
    if (isOn)
      off();
    else
      apply(selected || _setting("lastShader", ""));
  }

  function setEnabled(on) {
    if (on)
      apply(selected);
    else
      off();
  }

  function _remember(name) {
    if (!pluginApi || pluginApi.pluginSettings.lastShader === name)
      return;
    pluginApi.pluginSettings.lastShader = name;
    pluginApi.saveSettings();
  }

  // Rewrite one constant in the selected shader. Rapid slider moves collapse
  // into the latest value per key; the script re-applies the shader if active.
  property var _pendingParams: ({})

  function setParam(key, value) {
    var p = params.find(x => x.key === key);
    if (!p)
      return;
    var span = p.max - p.min;
    var decimals = span <= 1 ? 3 : (span <= 20 ? 2 : 1);
    var text = Number(value).toFixed(decimals);
    // keep local model in sync so sliders don't snap back
    root.params = params.map(x => x.key === key ? Object.assign({}, x, { value: parseFloat(text) }) : x);
    _pendingParams[key] = text;
    paramDebounce.restart();
  }

  Timer {
    id: paramDebounce
    interval: 120
    repeat: false
    onTriggered: root._flushParams()
  }

  function _flushParams() {
    var name = selected;
    var pending = _pendingParams;
    _pendingParams = ({});
    Object.keys(pending).forEach(function (key) {
      root._run([root.script, "param", name, key, pending[key]], null);
    });
  }

  Timer {
    interval: 5000
    running: true
    repeat: true
    onTriggered: root.refreshStatus()
  }

  Component.onCompleted: refresh()

  IpcHandler {
    target: "plugin:screen-filter"

    function toggle() {
      root.toggle();
    }

    function off() {
      root.off();
    }

    function set(name: string) {
      root.selected = name;
      root.loadParams();
      root.apply(name);
    }

    function status(): string {
      return root.active === "" ? "off" : root.active;
    }

    function togglePanel() {
      pluginApi.withCurrentScreen(screen => {
                                    pluginApi.togglePanel(screen);
                                  });
    }
  }
}
