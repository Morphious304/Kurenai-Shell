import QtQuick
import "."

// One camera control. Hidden if the camera does not have it, dimmed with a reason if locked.
Column {
    id: s
    property var app
    property string name
    property string label
    property bool active: true
    property string reason
    property bool log: false
    property string suffix
    readonly property var c: app.ctrls[name]
    readonly property real value: app.values[name] ?? 0
    property string shown: Math.round(value) + suffix
    readonly property real pos: !c ? 0 : log ? Math.log(value / c.min) / Math.log(c.max / c.min) : (value - c.min) / (c.max - c.min)

    function move(p) {
        p = Math.max(0, Math.min(1, p));
        const v = log ? c.min * Math.pow(c.max / c.min, p) : c.min + p * (c.max - c.min);
        app.setControl(name, Math.max(c.min, Math.min(c.max, Math.round(v / c.step) * c.step)));
    }

    visible: c !== undefined
    width: parent.width
    spacing: 4
    opacity: active ? 1 : 0.55
    Item {
        width: s.width; height: 16
        Txt { text: s.label; font.pixelSize: 12 }
        Txt { anchors.right: parent.right; text: s.shown; font.pixelSize: 12; font.family: Theme.fontMono }
    }
    Item {
        width: s.width; height: 20
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 4; radius: 2; color: CameraColors.border }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * s.pos; height: 4; radius: 2; color: CameraColors.accent }
        Rectangle { x: (parent.width - width) * s.pos; y: 3; width: 14; height: 14; radius: 7; color: CameraColors.text }
        MouseArea {
            anchors.fill: parent
            enabled: s.active
            preventStealing: true
            onPressed: mouse => s.move(mouse.x / width)
            onPositionChanged: mouse => { if (pressed) s.move(mouse.x / width); }
        }
    }
    Txt { visible: !s.active; text: s.reason; font.pixelSize: 11; color: CameraColors.muted }
}
