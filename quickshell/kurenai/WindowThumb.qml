import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// One window, drawn at the size the parent gives it: the window's real picture when the compositor lets us capture it
// (hyprland-toplevel-export), otherwise its icon on a dark tile. Never an empty hole.
//
//   capture   false: no capture at all (the panel is closed). true: ask Hyprland for the window's picture.
//   live      true: a continuous video of the window (costs GPU while shown). false: one still frame.
//   badge     small app icon in the corner
//   hot       the parent says this one is the keyboard selection
//   activated emitted on click (when interactive)
Item {
    id: root

    property var win: null
    property bool capture: false
    property bool live: false
    property bool badge: true
    property bool hot: false
    property bool interactive: true

    signal activated()

    readonly property bool isFocused: !!win && win.focused
    readonly property var source: (win && win.t) ? win.t.wayland : null
    readonly property bool captured: sc.hasContent && source !== null
    readonly property string iconSrc: IconResolver.source(Wm.iconName(win))
    readonly property bool roomy: width >= 70 && height >= 46

    // A ScreencopyView takes its first picture by itself as soon as it has a source, so a still view needs no extra call
    // (an extra captureFrame() before the capture context exists only logs "no recording context is ready").
    // Hyprland sometimes ends a capture (a window that is resizing, one on a hidden workspace); the context is then gone
    // and the tile stays. Try again a few times, a little later, then keep the tile.
    property int retries: 0
    property bool blank: false
    Timer {
        interval: 1200
        running: root.capture && root.source !== null && !sc.hasContent && root.retries < 3
        onTriggered: { root.retries++; root.blank = true; Qt.callLater(() => root.blank = false); }
    }
    onCaptureChanged: if (capture) retries = 0

    Rectangle {
        id: tile
        anchors.fill: parent
        radius: 4
        color: Theme.raised
        clip: true

        ScreencopyView {
            id: sc
            anchors.fill: parent
            captureSource: (root.capture && !root.blank) ? root.source : null
            live: root.live
            visible: hasContent
            paintCursor: false
        }

        // fallback: icon (or the first letter) and the title
        Column {
            visible: !root.captured
            anchors.centerIn: parent
            width: parent.width - 8
            spacing: 4
            IconImage {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.iconSrc !== ""
                implicitSize: Math.max(16, Math.min(48, Math.min(root.width, root.height) * 0.45))
                source: root.iconSrc
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.iconSrc === ""
                width: Math.max(16, Math.min(40, Math.min(root.width, root.height) * 0.4)); height: width
                radius: Theme.rSm
                color: Theme.surface
                Text {
                    anchors.centerIn: parent
                    text: ((root.win && root.win.cls) ? root.win.cls : "?").charAt(0).toUpperCase()
                    font.family: Theme.fontUi
                    font.pixelSize: Math.max(10, parent.width * 0.5)
                    font.weight: Font.Bold
                    color: Theme.rose
                }
            }
            Text {
                visible: root.roomy
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                maximumLineCount: 1
                text: root.win ? root.win.title : ""
                textFormat: Text.PlainText
                font.family: Theme.fontUi
                font.pixelSize: Theme.fsSmall
                color: Theme.muted
            }
        }
    }

    // corner badge (only when there is a real picture: the fallback already shows the icon)
    Rectangle {
        visible: root.badge && root.captured && root.iconSrc !== "" && root.width >= 64
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 4; bottomMargin: 4 }
        width: 20; height: 20
        radius: 5
        color: Theme.panelBg
        border.width: 1
        border.color: Theme.border
        IconImage { anchors.centerIn: parent; implicitSize: 14; source: root.iconSrc }
    }

    // the keyboard / focus frame is drawn on top so the picture is never covered
    Rectangle {
        anchors.fill: parent
        radius: 4
        color: "transparent"
        border.width: root.hot ? 2 : (root.isFocused ? 1 : 0)
        border.color: root.hot ? Theme.accent : Theme.accentText
        opacity: (root.hot || root.isFocused) ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
    }
    Rectangle {      // urgent
        visible: !!root.win && root.win.urgent
        anchors { top: parent.top; right: parent.right; margins: 4 }
        width: 8; height: 8; radius: 4
        color: Theme.amber
    }

    MouseArea {
        id: area
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
    Rectangle {      // hover wash
        anchors.fill: parent
        radius: 4
        color: Theme.text
        opacity: area.containsMouse && root.interactive ? 0.08 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
    }
}
