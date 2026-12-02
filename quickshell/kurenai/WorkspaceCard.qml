import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets

// One workspace as a small copy of the screen: every window drawn where it really is, and (optionally) a footer with
// the workspace number and one icon per window.
//
//   wsId        the workspace (1..99, or any id; an empty one is drawn as an empty screen)
//   cardWidth   the screen picture's width; its height follows the monitor's shape
//   capture     ask Hyprland for window pictures (turn off while the card is not on screen)
//   live        windows on this workspace show live video (only worth it while the workspace is visible)
//   footer      number + window icons under the picture
//   selected    keyboard selection frame
// Windows are placed from Hyprland's own numbers (position and size). Windows that sit on top of each other (monocle,
// floating over tiled) are stacked by how recently you used them; the footer icons reach the hidden ones.
Item {
    id: root

    property int wsId: 1
    property real cardWidth: 280
    property bool capture: false            // false: draw tiles only (the panel showing this card is closed)
    property bool live: false
    property bool footer: true
    property bool selected: false
    property bool interactive: true
    property bool showBadge: true
    property string hotAddress: ""          // the window the keyboard has selected
    property var matches: null              // search: { address: true } of the windows that match; the rest are dimmed

    signal chosen()                         // the workspace itself was clicked
    signal windowChosen(var win)

    // ---- geometry -------------------------------------------------------------------------------------------
    readonly property var ws: {
        const l = Hyprland.workspaces.values;
        for (let i = 0; i < l.length; i++) if (l[i].id === wsId) return l[i];
        return null;
    }
    readonly property var mon: (ws && ws.monitor) ? ws.monitor : Hyprland.focusedMonitor
    readonly property real monScale: (mon && mon.scale > 0) ? mon.scale : 1
    readonly property real monW: (mon && mon.width > 0) ? mon.width / monScale : 1920
    readonly property real monH: (mon && mon.height > 0) ? mon.height / monScale : 1080
    readonly property real k: cardWidth / monW
    readonly property real picH: Math.round(monH * k)

    readonly property bool isActive: !!ws && ws.active
    readonly property bool isFocusedWs: !!ws && ws.focused
    readonly property var wins: Wm.on(wsId)

    implicitWidth: cardWidth
    implicitHeight: picH + (footer ? foot.height + Theme.s1 : 0)

    // ---- picture ----------------------------------------------------------------------------------------------
    Rectangle {
        id: pic
        width: root.cardWidth
        height: root.picH
        radius: Theme.rSm
        color: Theme.bg
        clip: true
        border.width: root.selected ? 2 : 1
        border.color: root.selected ? Theme.accent : (root.isActive ? Theme.accentText : Theme.border)
        Behavior on border.color { ColorAnimation { duration: Theme.durFast } }

        gradient: Gradient {
            GradientStop { position: 0; color: Theme.surface }
            GradientStop { position: 1; color: Theme.bg }
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.interactive
            cursorShape: Qt.PointingHandCursor
            onClicked: root.chosen()
        }

        // empty workspace
        Text {
            visible: root.wins.length === 0
            anchors.centerIn: parent
            text: "空"
            font.family: Theme.fontDisplay
            font.pixelSize: Math.max(18, parent.height * 0.34)
            color: Theme.muted
            opacity: 0.35
        }

        Repeater {
            model: ScriptModel { values: root.wins; objectProp: "address" }
            delegate: WindowThumb {
                id: th
                required property var modelData
                win: modelData
                interactive: root.interactive
                badge: root.showBadge
                capture: root.capture
                live: root.live
                hot: root.hotAddress !== "" && modelData.address === root.hotAddress
                opacity: (root.matches === null || root.matches[modelData.address] === true) ? 1 : 0.28
                // x/y/width/height from Hyprland, scaled; kept inside the picture
                x: Math.max(0, Math.round((modelData.x - (root.mon ? root.mon.x : 0)) * root.k))
                y: Math.max(0, Math.round((modelData.y - (root.mon ? root.mon.y : 0)) * root.k))
                width: Math.max(10, Math.min(pic.width - x, Math.round(modelData.w * root.k)))
                height: Math.max(8, Math.min(pic.height - y, Math.round(modelData.h * root.k)))
                z: (modelData.floating ? 1000 : 0) + (200 - Math.min(modelData.rank, 199))
                onActivated: root.windowChosen(modelData)
            }
        }
    }

    // ---- footer: number + one icon per window -----------------------------------------------------------------
    Row {
        id: foot
        visible: root.footer
        anchors { top: pic.bottom; topMargin: Theme.s1; left: parent.left; right: parent.right }
        height: 24
        spacing: Theme.s2

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(22, num.implicitWidth + 12); height: 20
            radius: 10
            color: root.isActive ? Theme.accent : Theme.raised
            Text {
                id: num
                anchors.centerIn: parent
                text: root.wsId < 0 ? "S" : String(root.wsId)
                font.family: Theme.fontMono
                font.pixelSize: Theme.fsSmall
                font.weight: Font.Bold
                color: root.isActive ? Theme.inkOnAccent : Theme.text2
            }
        }

        Repeater {
            model: ScriptModel { values: root.wins.slice(0, 7); objectProp: "address" }
            delegate: Item {
                id: chip
                required property var modelData
                readonly property string src: IconResolver.source(Wm.iconName(modelData))
                width: 22; height: 22
                anchors.verticalCenter: parent.verticalCenter
                opacity: modelData.focused ? 1 : (cm.containsMouse ? 0.9 : 0.5)
                Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

                IconImage { anchors.centerIn: parent; implicitSize: 18; source: chip.src; visible: chip.src !== "" }
                Text {
                    visible: chip.src === ""
                    anchors.centerIn: parent
                    text: (chip.modelData.cls || "?").charAt(0).toUpperCase()
                    font.family: Theme.fontUi; font.pixelSize: Theme.fsBase; font.weight: Font.Bold
                    color: Theme.rose
                }
                Rectangle {
                    visible: chip.modelData.focused
                    anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                    width: 12; height: 2; radius: 1; color: Theme.accent
                }
                MouseArea {
                    id: cm
                    anchors.fill: parent
                    enabled: root.interactive
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.windowChosen(chip.modelData)
                }
            }
        }

        Text {
            visible: root.wins.length > 7
            anchors.verticalCenter: parent.verticalCenter
            text: "+" + (root.wins.length - 7)
            font.family: Theme.fontMono; font.pixelSize: Theme.fsSmall
            color: Theme.muted
        }
    }
}
