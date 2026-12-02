import QtQuick
import Quickshell
import Quickshell.Hyprland

// Shape carries the state, not colour alone:
//   active   = wide vermilion pill
//   occupied = solid bone dot
//   empty    = hollow ring
//   urgent   = amber dot
// Workspaces 1-5 always show; higher ones appear only while they exist.
// Hover a dot for a moment and a small picture of that workspace and its windows hangs under it (like a browser's tab
// preview); moving to the next dot swaps it at once. Click the preview's window to focus it. Middle-click a dot: the
// full workspace overview.
Item {
    id: root

    required property var monitor      // HyprlandMonitor for the screen this bar is on

    implicitWidth: row.implicitWidth
    implicitHeight: Theme.barHeight

    function find(id) {
        const list = Hyprland.workspaces.values;
        for (let i = 0; i < list.length; i++) {
            if (list[i].id === id) return list[i];
        }
        return null;
    }

    readonly property var ids: {
        const out = [1, 2, 3, 4, 5];
        const list = Hyprland.workspaces.values;
        for (let i = 0; i < list.length; i++) {
            if (list[i].id > 5) out.push(list[i].id);
        }
        out.sort((a, b) => a - b);
        return out;
    }

    Row {
        id: row
        height: parent.height

        Repeater {
            // ScriptModel diffs the list, so delegates (and their animations) survive updates
            model: ScriptModel { values: root.ids }

            delegate: Item {
                id: cell
                required property int modelData

                readonly property var ws: root.find(modelData)
                readonly property bool isActive: !!ws && ws.active && ws.monitor === root.monitor
                readonly property bool isOccupied: !!ws && ws.toplevels.values.length > 0
                readonly property bool isUrgent: !!ws && ws.urgent && !isActive

                width: pill.width + Theme.s4
                height: row.height

                Rectangle {
                    id: pill
                    anchors.centerIn: parent
                    width: cell.isActive ? 20 : 8
                    height: 8
                    radius: 4
                    Behavior on width { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } }

                    color: cell.isActive ? Theme.accent
                         : cell.isUrgent ? Theme.amber
                         : cell.isOccupied ? (area.containsMouse ? Theme.text : Theme.text2)
                         : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.durFast } }

                    border.width: (cell.isActive || cell.isUrgent || cell.isOccupied) ? 0 : 1
                    border.color: area.containsMouse ? Theme.teal : Theme.muted
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: m => m.button === Qt.MiddleButton ? UiState.toggleOverview() : Compositor.focusWorkspace(cell.modelData)
                    onContainsMouseChanged: root.dotHover(cell, containsMouse)
                }
            }
        }
    }

    // ---- hover preview -----------------------------------------------------------------------------------------
    property int hoverId: 0          // the dot under the pointer (0 = none)
    property var hoverCell: null
    property bool popHover: false    // the pointer is inside the preview itself
    property int shownId: 0          // the workspace being previewed (0 = hidden)
    property var shownCell: null

    function dotHover(cell, inside) {
        if (inside) { hoverId = cell.modelData; hoverCell = cell; }
        else if (hoverCell === cell) { hoverId = 0; hoverCell = null; }
    }
    onHoverIdChanged: {
        if (hoverId > 0) {
            hideTimer.stop();
            if (shownId > 0) { shownId = hoverId; shownCell = hoverCell; }      // already open: follow the pointer at once
            else if (Config.previewOnHover && !UiState.overviewOpen) showTimer.restart();
        } else {
            showTimer.stop();
            hideTimer.restart();
        }
    }
    onPopHoverChanged: { if (popHover) hideTimer.stop(); else hideTimer.restart(); }

    Timer {
        id: showTimer
        interval: Math.max(0, Config.previewDelay)
        onTriggered: if (root.hoverId > 0) { root.shownId = root.hoverId; root.shownCell = root.hoverCell; }
    }
    Timer {
        id: hideTimer
        interval: 170
        onTriggered: if (root.hoverId === 0 && !root.popHover) root.shownId = 0
    }

    // while a preview is up, keep window positions fresh (and fetch them once on opening)
    property bool _watching: false
    onShownIdChanged: {
        const on = shownId > 0;
        if (on !== _watching) { _watching = on; Wm.watchers += on ? 1 : -1; if (on) Wm.refreshNow(); }
        if (!on) popHover = false;
    }
    Connections { target: UiState; function onOverviewOpenChanged() { if (UiState.overviewOpen) root.shownId = 0; } }

    PopupWindow {
        id: pop
        visible: root.shownId > 0 && root.shownCell !== null
        anchor.item: root
        // centred under the dot, but kept inside the bar's width (not left to the compositor to slide it)
        anchor.rect.x: {
            if (!root.shownCell) return 0;
            const ox = root.mapToItem(null, 0, 0).x;
            const winW = root.Window.window ? root.Window.window.width : 0;
            let cx = ox + root.shownCell.x + root.shownCell.width / 2;
            if (winW > 0) cx = Math.max(box.width / 2 + Theme.s2, Math.min(winW - box.width / 2 - Theme.s2, cx));
            return cx - ox;
        }
        anchor.rect.y: root.height - 1
        anchor.rect.width: 1
        anchor.rect.height: 1
        anchor.edges: Edges.Bottom
        anchor.gravity: Edges.Bottom
        anchor.adjustment: PopupAdjustment.SlideX
        implicitWidth: box.width
        implicitHeight: box.height
        color: "transparent"

        Surface {
            id: box
            accent: false
            width: card.implicitWidth + Theme.s3 * 2
            height: card.implicitHeight + Theme.s3 * 2
            opacity: root.shownId > 0 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.durFast } }

            HoverHandler { onHoveredChanged: root.popHover = hovered }

            WorkspaceCard {
                id: card
                x: Theme.s3; y: Theme.s3
                wsId: root.shownId > 0 ? root.shownId : 1
                cardWidth: Math.max(140, Math.min(480, Config.previewWidth))
                footer: true
                capture: pop.visible
                live: Config.previewLive && pop.visible && !!ws && ws.active
                onChosen: { Compositor.focusWorkspace(wsId); }
                onWindowChosen: win => Wm.focusWindow(win)
            }
        }
    }

    // Scroll over the strip to step through open workspaces
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => Compositor.cycleWorkspace(e.angleDelta.y > 0 ? -1 : 1)
    }
}
