import QtQuick
import "."
Rectangle {
    id: chip
    property string label
    property bool on: false
    property bool dim: false
    signal clicked
    implicitWidth: t.implicitWidth + 28
    implicitHeight: 44
    radius: Theme.rMd
    color: on ? CameraColors.accent : CameraColors.panelBg
    border.width: hover.hovered ? 1 : 0
    border.color: CameraColors.text
    opacity: dim ? 0.55 : 1
    Txt { id: t; anchors.centerIn: parent; text: chip.label; font.weight: Font.DemiBold
          color: chip.on ? CameraColors.inkOnAccent : CameraColors.text }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: chip.clicked() }
}
