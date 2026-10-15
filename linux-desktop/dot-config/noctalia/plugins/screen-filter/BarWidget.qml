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
  readonly property bool isOn: mainInstance?.isOn ?? false
  readonly property string active: mainInstance?.active ?? ""

  implicitWidth: Style.capsuleHeight
  implicitHeight: Style.capsuleHeight

  function tooltipText() {
    return "Screen filter: " + (root.isOn ? root.active : "off")
        + "\nClick: toggle " + (mainInstance?.selected ?? "")
        + "\nRight click: tune";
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
      icon: "color-filter"
      pointSize: Style.fontSizeL
      color: root.isOn ? Color.mPrimary : (mouseArea.containsMouse ? Color.mOnHover : Color.mOnSurface)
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
  }
}
