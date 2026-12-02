import QtQuick
import Quickshell.Hyprland

// Active window title, elided on the right. Falls back to a muted "Desktop".
Item {
    id: root

    property real maxWidth: 480

    readonly property var activeWin: Hyprland.activeToplevel
    // Quickshell learns the active window only from events, so straight after the shell starts there is none:
    // then the window Hyprland lists as the one used last (focus history 0) on this workspace stands in.
    readonly property string shownTitle: {
        if (activeWin && activeWin.title) return activeWin.title;
        const w = Wm.windows;
        for (let i = 0; i < w.length; i++) if (w[i].focused) return w[i].title;
        return "";
    }

    implicitWidth: Math.min(Math.ceil(metrics.advanceWidth) + 2, maxWidth)
    implicitHeight: Theme.itemHeight

    TextMetrics {
        id: metrics
        font: label.font
        text: label.text
    }

    Text {
        id: label
        anchors.fill: parent
        text: root.shownTitle !== "" ? root.shownTitle : "Desktop"
        color: root.shownTitle !== "" ? Theme.text : Theme.muted
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.family: Theme.fontUi
        font.pixelSize: Theme.fsBase
        font.weight: Font.Medium
    }
}
