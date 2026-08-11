import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Widgets

ColumnLayout {
  id: root

  property var pluginApi: null

  property string editLightIp:
    pluginApi?.pluginSettings?.lightIp ||
    pluginApi?.manifest?.metadata?.defaultSettings?.lightIp ||
    "192.168.178.122"

  property string editLightPort: String(
    pluginApi?.pluginSettings?.lightPort ||
    pluginApi?.manifest?.metadata?.defaultSettings?.lightPort ||
    9123)

  property int editPollInterval:
    pluginApi?.pluginSettings?.pollInterval ||
    pluginApi?.manifest?.metadata?.defaultSettings?.pollInterval ||
    5000

  spacing: Style.marginM

  NText {
    text: "Key Light"
    font.pointSize: Style.fontSizeXL
    font.bold: true
  }

  NText {
    text: "Elgato Key Light connection settings."
    color: Color.mSecondary
    Layout.fillWidth: true
    wrapMode: Text.Wrap
  }

  NDivider {
    Layout.fillWidth: true
    Layout.topMargin: Style.marginM
    Layout.bottomMargin: Style.marginM
  }

  NTextInput {
    Layout.fillWidth: true
    label: "Light IP address"
    description: "IPv4 address of the Key Light on your network"
    placeholderText: "192.168.178.122"
    text: root.editLightIp
    onTextChanged: root.editLightIp = text
  }

  NTextInput {
    Layout.fillWidth: true
    label: "Port"
    description: "Elgato API port (default 9123)"
    placeholderText: "9123"
    text: root.editLightPort
    onTextChanged: root.editLightPort = text
  }

  NLabel {
    label: "Poll interval"
    description: "How often to refresh the light state (" + root.editPollInterval + " ms)"
  }

  NSlider {
    Layout.fillWidth: true
    from: 1000
    to: 30000
    stepSize: 1000
    value: root.editPollInterval
    onMoved: root.editPollInterval = Math.round(value)
  }

  function saveSettings() {
    if (!pluginApi) {
      Logger.e("Keylight", "Cannot save: pluginApi is null");
      return;
    }
    pluginApi.pluginSettings.lightIp = root.editLightIp.trim();
    pluginApi.pluginSettings.lightPort = parseInt(root.editLightPort) || 9123;
    pluginApi.pluginSettings.pollInterval = root.editPollInterval;
    pluginApi.saveSettings();
    Logger.i("Keylight", "Settings saved");
  }
}
