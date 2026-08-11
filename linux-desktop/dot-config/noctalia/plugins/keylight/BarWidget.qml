import QtQuick
import Quickshell
import qs.Commons
import qs.Widgets
import qs.Services.UI

Item {
  id: root

  property var pluginApi: null
  property ShellScreen screen
  property string widgetId: ""
  property string section: ""
  property int sectionWidgetIndex: -1
  property int sectionWidgetsCount: 0

  readonly property var mainInstance: pluginApi?.mainInstance
  readonly property bool reachable: mainInstance?.reachable ?? false
  readonly property bool lightOn: mainInstance?.lightOn ?? false

  implicitWidth: Style.capsuleHeight
  implicitHeight: Style.capsuleHeight

  function tooltipText() {
    if (!root.reachable)
      return "Key Light: offline";
    return "Key Light: " + (root.lightOn ? "on" : "off")
        + "\nBrightness: " + (mainInstance?.brightness ?? 0) + "%"
        + "\nTemperature: " + (mainInstance?.kelvin ?? 0) + "K"
        + "\nScroll: warmer/cooler";
  }

  Rectangle {
    id: visualCapsule
    x: Style.pixelAlignCenter(parent.width, width)
    y: Style.pixelAlignCenter(parent.height, height)
    width: Style.capsuleHeight
    height: Style.capsuleHeight
    color: mouseArea.containsMouse ? Color.mHover : Style.capsuleColor
    radius: Style.radiusL

    NIcon {
      anchors.centerIn: parent
      icon: !root.reachable ? "bulb-off" : (root.lightOn ? "bulb-filled" : "bulb")
      pointSize: Style.fontSizeL
      color: root.reachable && root.lightOn
             ? Color.mPrimary
             : (mouseArea.containsMouse ? Color.mOnHover : Color.mOnSurface)
      opacity: root.reachable ? 1.0 : 0.4
    }
  }

  MouseArea {
    id: mouseArea
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton

    onEntered: TooltipService.show(root, root.tooltipText(), BarService.getTooltipDirection(root.screen?.name))
    onExited: TooltipService.hide(root)

    onClicked: mouse => {
      TooltipService.hide(root);
      if (mouse.button === Qt.LeftButton) {
        mainInstance?.toggle();
      } else if (mouse.button === Qt.RightButton && pluginApi) {
        pluginApi.openPanel(root.screen, root);
      }
    }

    onWheel: wheel => {
      TooltipService.hide(root);
      mainInstance?.stepTemperature(wheel.angleDelta.y > 0 ? 1 : -1);
    }
  }
}
