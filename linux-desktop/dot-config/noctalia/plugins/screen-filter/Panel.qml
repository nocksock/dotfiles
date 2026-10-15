import QtQuick
import QtQuick.Controls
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
  readonly property var params: mainInstance?.params ?? []
  readonly property var shaderModel: (mainInstance?.shaders ?? []).map(n => ({ key: n, name: n }))

  readonly property real paramRowHeight: 74
  property real contentPreferredWidth: 400 * Style.uiScaleRatio
  property real contentPreferredHeight: Math.min(720, 200 + paramRowHeight * Math.max(1, params.length)) * Style.uiScaleRatio

  anchors.fill: parent

  function format(p) {
    var span = p.max - p.min;
    var decimals = span <= 1 ? 3 : (span <= 20 ? 2 : 1);
    return Number(p.value).toFixed(decimals);
  }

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
              icon: "color-filter"
              pointSize: Style.fontSizeL
              color: (mainInstance?.isOn ?? false) ? Color.mPrimary : Color.mOnSurface
            }

            NText {
              text: "Screen filter"
              pointSize: Style.fontSizeL
              font.weight: Style.fontWeightBold
              color: Color.mOnSurface
              Layout.fillWidth: true
            }

            NText {
              text: (mainInstance?.isOn ?? false) ? mainInstance.active : "off"
              pointSize: Style.fontSizeS
              color: Color.mOnSurfaceVariant
            }
          }

          NToggle {
            Layout.fillWidth: true
            label: "Enabled"
            checked: mainInstance?.isOn ?? false
            onToggled: checked => mainInstance?.setEnabled(checked)
          }

          NComboBox {
            Layout.fillWidth: true
            label: "Shader"
            model: root.shaderModel
            currentKey: mainInstance?.selected ?? ""
            onSelected: key => mainInstance?.select(key)
          }

          NText {
            visible: root.params.length === 0
            Layout.fillWidth: true
            text: "This shader has no tunable constants."
            wrapMode: Text.Wrap
            color: Color.mOnSurfaceVariant
          }

          NScrollView {
            id: paramScroll
            visible: root.params.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            horizontalPolicy: ScrollBar.AlwaysOff
            verticalPolicy: ScrollBar.AsNeeded

            ColumnLayout {
              width: paramScroll.availableWidth
              spacing: Style.marginS

              Repeater {
                model: root.params

                NValueSlider {
                  id: paramSlider
                  required property var modelData
                  Layout.fillWidth: true
                  label: modelData.key
                  description: modelData.description
                  from: modelData.min
                  to: modelData.max
                  stepSize: (modelData.max - modelData.min) / 200
                  text: root.format(modelData)
                  onMoved: v => mainInstance?.setParam(modelData.key, v)
                  Binding on value {
                    when: !paramSlider.sliderActive
                    restoreMode: Binding.RestoreNone
                    value: paramSlider.modelData.value
                  }
                }
              }
            }
          }

        }
      }
    }
  }
}
