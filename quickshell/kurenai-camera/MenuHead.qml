import QtQuick
import "."

// A section label inside a floating menu: a vermilion kanji and a short grey word.
// The gap above is bigger than the menu's normal spacing, so a label reads as belonging to the buttons below it
// (`topGap: 0` for the first label in a menu).
Item {
    property string kanji
    property string title
    property int topGap: 8
    width: parent ? parent.width : 0
    height: label.height + topGap
    Row {
        id: label
        y: parent.topGap
        spacing: 8
        Txt {
            anchors.verticalCenter: parent.verticalCenter
            text: parent.parent.kanji; font.family: Theme.fontDisplay; font.pixelSize: 16; color: CameraColors.accent
        }
        Txt {
            anchors.verticalCenter: parent.verticalCenter
            text: parent.parent.title; font.pixelSize: Theme.fsSmall; font.letterSpacing: 1.2; font.capitalization: Font.AllUppercase
            color: CameraColors.muted
        }
    }
}
