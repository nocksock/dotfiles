import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons

Item {
  id: root

  property var pluginApi: null

  // Re-resolve settings when the pluginSettings object is replaced (e.g. after save)
  property var settingsWatcher: pluginApi?.pluginSettings
  onSettingsWatcherChanged: settingsVersion++
  onPluginApiChanged: if (pluginApi) settingsVersion++
  property int settingsVersion: 0

  property string lightIp: _setting("lightIp", "192.168.178.122")
  property int lightPort: _setting("lightPort", 9123)
  property int pollInterval: _setting("pollInterval", 5000)

  function _setting(key, fallback) {
    return pluginApi?.pluginSettings?.[key] ?? pluginApi?.manifest?.metadata?.defaultSettings?.[key] ?? fallback;
  }

  onSettingsVersionChanged: {
    lightIp = _setting("lightIp", "192.168.178.122");
    lightPort = _setting("lightPort", 9123);
    pollInterval = _setting("pollInterval", 5000);
    refresh();
  }

  readonly property string apiUrl: "http://" + lightIp + ":" + lightPort + "/elgato/lights"

  // ── Light state ─────────────────────────────────────────────────────────
  property bool reachable: false
  property bool lightOn: false
  property int brightness: 20
  // Elgato temperature scale in mireds: 143 (~7000K cool) … 344 (~2900K warm)
  property int mireds: 250
  readonly property int kelvin: Math.round(1000000 / mireds)

  readonly property int miredsMin: 143
  readonly property int miredsMax: 344
  readonly property int kelvinMin: 2900
  readonly property int kelvinMax: 7000

  function clamp(v, lo, hi) {
    return Math.max(lo, Math.min(hi, v));
  }

  function kelvinToMireds(k) {
    return clamp(Math.round(1000000 / clamp(k, kelvinMin, kelvinMax)), miredsMin, miredsMax);
  }

  // ── HTTP ────────────────────────────────────────────────────────────────
  function _applyState(responseText) {
    try {
      var light = JSON.parse(responseText).lights[0];
      root.lightOn = light.on === 1;
      root.brightness = light.brightness;
      root.mireds = light.temperature;
      root.reachable = true;
    } catch (e) {
      Logger.e("Keylight", "Failed to parse light state: " + e);
      root.reachable = false;
    }
  }

  // QML's XMLHttpRequest has no timeout support; a watchdog Timer aborts the
  // in-flight request instead. One request at a time, latest wins.
  property var _pendingXhr: null

  Timer {
    id: xhrWatchdog
    interval: 2000
    onTriggered: {
      var xhr = root._pendingXhr;
      root._pendingXhr = null;
      if (xhr)
        xhr.abort();
      root.reachable = false;
    }
  }

  function _request(method, body) {
    if (_pendingXhr) {
      var stale = _pendingXhr;
      _pendingXhr = null;
      stale.abort();
    }
    var xhr = new XMLHttpRequest();
    _pendingXhr = xhr;
    xhrWatchdog.restart();
    xhr.onreadystatechange = function () {
      if (xhr.readyState !== XMLHttpRequest.DONE)
        return;
      if (root._pendingXhr !== xhr)
        return; // aborted by watchdog or superseded — already handled
      root._pendingXhr = null;
      xhrWatchdog.stop();
      if (xhr.status === 200) {
        _applyState(xhr.responseText);
      } else {
        root.reachable = false;
      }
    };
    xhr.open(method, apiUrl);
    if (body !== undefined) {
      xhr.setRequestHeader("Content-Type", "application/json");
      xhr.send(JSON.stringify(body));
    } else {
      xhr.send();
    }
  }

  function refresh() {
    _request("GET");
  }

  function _put(on, bri, mir) {
    var b = clamp(Math.round(bri), 0, 100);
    var m = clamp(Math.round(mir), miredsMin, miredsMax);
    // Optimistic update: apply locally right away so the UI doesn't snap back
    // to stale values while the PUT round-trips; the response confirms it.
    root.lightOn = !!on;
    root.brightness = b;
    root.mireds = m;
    _request("PUT", {
               "numberOfLights": 1,
               "lights": [{
                   "on": on ? 1 : 0,
                   "brightness": b,
                   "temperature": m
                 }]
             });
  }

  // ── Public API (used by BarWidget/Panel/IPC) ────────────────────────────
  function toggle() {
    if (!reachable)
      return;
    _put(!lightOn, brightness, mireds);
  }

  function setLightOn(on) {
    if (!reachable)
      return;
    _put(on, brightness, mireds);
  }

  function setBrightness(n) {
    if (!reachable)
      return;
    _put(true, n, mireds);
  }

  function setKelvin(k) {
    if (!reachable)
      return;
    _put(true, brightness, kelvinToMireds(k));
  }

  // direction: +1 = warmer (more mireds), -1 = cooler. Step 20 mireds like the old waybar script.
  function stepTemperature(direction) {
    if (!reachable)
      return;
    _put(lightOn, brightness, clamp(mireds + direction * 20, miredsMin, miredsMax));
  }

  Timer {
    interval: root.pollInterval
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  IpcHandler {
    target: "plugin:keylight"

    function toggle() {
      root.toggle();
    }

    function status(): string {
      return JSON.stringify({
                              "reachable": root.reachable,
                              "on": root.lightOn,
                              "brightness": root.brightness,
                              "kelvin": root.kelvin
                            });
    }

    function refresh() {
      root.refresh();
    }

    function togglePanel() {
      pluginApi.withCurrentScreen(screen => {
                                    pluginApi.togglePanel(screen);
                                  });
    }
  }
}
