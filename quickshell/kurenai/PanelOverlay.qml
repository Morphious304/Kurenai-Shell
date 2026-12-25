import QtQuick
import Quickshell
import Quickshell.Wayland

// Shared shell for every popover (notification centre, launcher, later quick settings).
// A full-screen, fully transparent layer surface that:
//   * appears on the focused monitor only,
//   * takes keyboard focus while open (Escape works, the launcher can type immediately),
//   * closes when you click anywhere outside the panel.
// Nothing is dimmed, so the wallpaper keeps its colours.
// Put a Surface as the child; it is placed according to `place`.
// (The child must have an explicit size; Surface does.)
PanelWindow {
    id: win

    property bool open: false
    property string place: "top-right"     // "top-right" | "top-center"
    // "top-center" only: hang from the bar's lower edge (the Surface must then be a DockShape
    // design, see Launcher.qml) instead of floating at 16% of the screen height.
    property bool docked: false
    // "top-center", not docked: how far down the screen the panel starts (fraction of the screen height)
    property real topFraction: 0.16
    property string layerName: "kurenai-panel"
    signal dismissed()

    // true = only the panel itself takes the pointer; everything outside goes to the windows underneath.
    // Needed while a file is dragged out: this surface covers the screen, so the drop could not reach them.
    property bool passThrough: false
    mask: passThrough ? cardRegion : null           // null = the whole surface, as always
    readonly property Region cardRegion: Region { item: holder }

    default property alias content: holder.data

    screen: Compositor.focusedScreen
    visible: open || holder.opacity > 0.01

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    WlrLayershell.namespace: layerName
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // click outside = close
    MouseArea {
        anchors.fill: parent
        onClicked: win.dismissed()
    }

    FocusScope {
        id: keys
        anchors.fill: parent
        focus: win.open
        Keys.onEscapePressed: win.dismissed()

        // Clip window. Docked: it starts one pixel above the bar's lower edge (to cover the bar's
        // hairline) and clips, so the panel slides out from under the bar instead of drawing over it.
        // Not docked: it is just the whole screen, exactly as before.
        Item {
            id: viewport
            y: win.docked ? Theme.barHeight - 1 : 0
            width: parent.width
            height: parent.height - y
            clip: win.docked

            Item {
                id: holder
                // Children decide their own size; we only position and fade.
                readonly property real childW: childrenRect.width
                readonly property real childH: childrenRect.height
                width: childW
                height: childH

                x: win.place === "top-center" ? Math.round((parent.width - width) / 2)
                                              : parent.width - width - Theme.popupMargin
                y: win.docked ? 0
                   : win.place === "top-center" ? Math.round(parent.height * win.topFraction)
                                                : Theme.barHeight + Theme.popupMargin

                opacity: win.open ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } }

                // floating: slide in 8px from the edge it is anchored to
                // docked:   drop out of the bar (slide down by the panel's own height)
                transform: Translate {
                    y: win.open ? 0 : (win.docked ? -(holder.height + 2) : -8)
                    Behavior on y { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } }
                }
            }
        }
    }
}
