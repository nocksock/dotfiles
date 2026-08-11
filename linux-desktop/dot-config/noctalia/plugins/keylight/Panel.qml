import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Widgets

Item {
  id: root

  property var pluginApi: null
  readonly property var geometryPlaceholder: panelContainer
  readonly property bool allowAttach: true

  readonly property var mainInstance: pluginApi?.mainInstance
  readonly property bool reachable: mainInstance?.reachable ?? false

  property real contentPreferredWidth: 340 * Style.uiScaleRatio
  property real contentPreferredHeight: (reachable ? 250 : 140) * Style.uiScaleRatio

  anchors.fill: parent

  Rectangle {
    id: panelContainer
    anchors.fill: parent
    color: "transparent"

    ColumnLayout {
      anchors.fill: parent
      anchors.margins: Style.marginM
      spacing: Style.marginM

      NBox {
        Layout.fillWidth: true
        Layout.fillHeight: true

        ColumnLayout {
          anchors.fill: parent
          anchors.margins: Style.marginM
          spacing: Style.marginM

          RowLayout {
            Layout.fillWidth: true
            spacing: Style.marginS

            NIcon {
              icon: root.reachable && (mainInstance?.lightOn ?? false) ? "bulb-filled" : "bulb"
              pointSize: Style.fontSizeL
              color: root.reachable && (mainInstance?.lightOn ?? false) ? Color.mPrimary : Color.mOnSurface
            }

            NText {
              text: "Key Light"
              pointSize: Style.fontSizeL
              font.weight: Style.fontWeightBold
              color: Color.mOnSurface
              Layout.fillWidth: true
            }

            NText {
              text: root.reachable ? (mainInstance?.lightOn ? "On" : "Off") : "Offline"
              pointSize: Style.fontSizeS
              color: Color.mOnSurfaceVariant
            }
          }

          NText {
            visible: !root.reachable
            Layout.fillWidth: true
            text: "Key Light is not reachable at " + (mainInstance?.lightIp ?? "") + ". It keeps being polled and will reappear when back online."
            wrapMode: Text.Wrap
            color: Color.mOnSurfaceVariant
          }

          NToggle {
            visible: root.reachable
            Layout.fillWidth: true
            label: "Power"
            checked: mainInstance?.lightOn ?? false
            onToggled: checked => mainInstance?.setLightOn(checked)
          }

          NLabel {
            visible: root.reachable
            label: "Brightness"
            description: (mainInstance?.brightness ?? 0) + "%"
          }

          NSlider {
            id: brightnessSlider
            visible: root.reachable
            Layout.fillWidth: true
            from: 0
            to: 100
            stepSize: 5
            onPressedChanged: {
              if (!pressed)
                mainInstance?.setBrightness(value);
            }
            Binding on value {
              when: !brightnessSlider.pressed
              restoreMode: Binding.RestoreNone
              value: root.mainInstance?.brightness ?? 0
            }
          }

          NLabel {
            visible: root.reachable
            label: "Temperature"
            description: (mainInstance?.kelvin ?? 0) + "K (warm ← → cool)"
          }

          NSlider {
            id: temperatureSlider
            visible: root.reachable
            Layout.fillWidth: true
            from: 2900
            to: 7000
            stepSize: 100
            onPressedChanged: {
              if (!pressed)
                mainInstance?.setKelvin(value);
            }
            Binding on value {
              when: !temperatureSlider.pressed
              restoreMode: Binding.RestoreNone
              value: root.mainInstance?.kelvin ?? 5000
            }
          }
        }
      }
    }
  }
}
