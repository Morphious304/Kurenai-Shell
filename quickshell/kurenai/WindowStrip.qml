import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets

// The bar's centre: one icon per window on this screen's workspace, in the order they were opened.
//   the window you are in   full colour, a soft plate and a vermilion rule under it
//   the others              faded; they brighten when the pointer is over them
//   hover                   after a short pause (Settings > Workspaces) that window is focused; a click does it at once
//   no windows              a muted "Desktop"
// More windows than fit: the rest collapse into a "+N" that opens the workspace overview.
Item {
    id: root

    required property var monitor            // HyprlandMonitor of the screen this bar is on
    property real maxWidth: 480

    readonly property var ws: monitor ? monitor.activeWorkspace : null
    readonly property var wins: { const w = Wm.windows; return ws ? Wm.on(ws.id) : []; }

    readonly property int cell: 30
    readonly property int fit: Math.max(1, Math.floor((maxWidth + Theme.s1) / (cell + Theme.s1)))
    readonly property int shown: Math.min(wins.length, Math.min(Config.stripMaxIcons, wins.length > fit ? fit - 1 : fit))
    readonly property int hidden: wins.length - shown

    // the one that is "lit": the focused window; on a screen you are not working on, the one you used last
    readonly property string litAddress: {
        let best = null;
        for (let i = 0; i < wins.length; i++) {
            if (wins[i].focused) return wins[i].address;
            if (best === null || wins[i].rank < best.rank) best = wins[i];
        }
        return best ? best.address : "";
    }

    implicitWidth: wins.length === 0 ? idle.implicitWidth : Math.min(maxWidth, row.width)
    implicitHeight: Theme.itemHeight

    Text {
        id: idle
        visible: root.wins.length === 0
        anchors.centerIn: parent
        text: "Desktop"
        font.family: Theme.fontUi
        font.pixelSize: Theme.fsBase
        font.weight: Font.Medium
        color: Theme.muted
    }

    // ---- hover state shared by the icons --------------------------------------------------------------------
    property var hoverWin: null
    property var hoverArea: null             // the MouseArea of the hovered icon (to know where the pointer is)

    // where the pointer is, in layout pixels (the bar sits at the top-left corner of its screen)
    function pointerNow() {
        if (!hoverArea) return null;
        const p = hoverArea.mapToItem(null, hoverArea.mouseX, hoverArea.mouseY);
        return { x: p.x + (monitor ? monitor.x : 0), y: p.y + (monitor ? monitor.y : 0) };
    }
    function switchTo(win) {
        const w = Wm.fresh(win) || win;
        Wm.focusWindow(w, pointerNow());
    }

    Timer {
        id: switchTimer
        interval: Math.max(0, Config.stripHoverDelay)
        onTriggered: {
            if (!root.hoverWin) return;
            const w = Wm.fresh(root.hoverWin);                 // not the copy from when the pointer arrived
            if (w && !w.focused) root.switchTo(w);
        }
    }
    Timer {
        id: tipTimer
        interval: 450
        onTriggered: tip.show = root.hoverWin !== null
    }
    onHoverWinChanged: {
        if (hoverWin === null) { switchTimer.stop(); tipTimer.stop(); tip.hideSoon(); return; }
        if (Config.stripHoverFocus) switchTimer.restart();
        if (!tip.show) tipTimer.restart();
    }

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Theme.s1
        visible: root.wins.length > 0

        Repeater {
            model: ScriptModel { values: root.wins.slice(0, root.shown); objectProp: "address" }

            delegate: Item {
                id: btn
                required property var modelData
                readonly property bool lit: modelData.address === root.litAddress
                readonly property string src: IconResolver.source(Wm.iconName(modelData))
                width: root.cell
                height: Theme.itemHeight

                Rectangle {          // soft plate behind the lit one
                    anchors.fill: parent
                    radius: Theme.rSm
                    color: btn.lit ? Theme.raised : Theme.text
                    opacity: btn.lit ? 1 : (m.containsMouse ? 0.08 : 0)
                    Behavior on opacity { NumberAnimation { duration: Theme.durFast } }
                    Behavior on color { ColorAnimation { duration: Theme.durFast } }
                }

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 18
                    source: btn.src
                    visible: btn.src !== ""
                    opacity: btn.lit ? 1 : (m.containsMouse ? 0.85 : 0.42)
                    Behavior on opacity { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } }
                }
                Text {               // no icon anywhere: the app's first letter
                    visible: btn.src === ""
                    anchors.centerIn: parent
                    text: (btn.modelData.cls || btn.modelData.title || "?").charAt(0).toUpperCase()
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.fsBase + 1
                    font.weight: Font.Bold
                    color: btn.lit ? Theme.text : Theme.muted
                    opacity: btn.lit ? 1 : (m.containsMouse ? 0.85 : 0.6)
                }

                Rectangle {          // vermilion rule: the window you are in
                    anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 1 }
                    width: btn.lit ? 12 : 0
                    height: 2
                    radius: 1
                    color: Theme.accent
                    Behavior on width { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } }
                }
                Rectangle {          // urgent
                    visible: btn.modelData.urgent && !btn.lit
                    anchors { top: parent.top; right: parent.right; topMargin: 3; rightMargin: 4 }
                    width: 6; height: 6; radius: 3
                    color: Theme.amber
                }

                MouseArea {
                    id: m
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: { root.hoverArea = m; root.hoverWin = btn.modelData; }
                    onExited: if (root.hoverWin && root.hoverWin.address === btn.modelData.address) { root.hoverWin = null; root.hoverArea = null; }
                    onClicked: { switchTimer.stop(); root.hoverArea = m; root.switchTo(btn.modelData); }
                }
            }
        }

        // "+N": the rest
        Item {
            visible: root.hidden > 0
            width: more.implicitWidth + Theme.s3
            height: Theme.itemHeight
            Text {
                id: more
                anchors.centerIn: parent
                text: "+" + root.hidden
                font.family: Theme.fontMono
                font.pixelSize: Theme.fsSmall
                color: mm.containsMouse ? Theme.text : Theme.muted
            }
            MouseArea {
                id: mm
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: UiState.toggleOverview()
            }
        }
    }

    // ---- title tooltip ---------------------------------------------------------------------------------------
    // Hangs under the hovered icon. A window title can be long: it is elided at 420 px.
    Timer { id: tipHide; interval: 120; onTriggered: if (root.hoverWin === null) tip.show = false }
    PopupWindow {
        id: tip
        property bool show: false
        function hideSoon() { tipHide.restart(); }

        visible: show
        anchor.item: root
        anchor.rect.x: row.x + tipX()
        anchor.rect.y: root.height + 2
        anchor.rect.width: 1
        anchor.rect.height: 1
        anchor.edges: Edges.Bottom
        anchor.gravity: Edges.Bottom
        anchor.adjustment: PopupAdjustment.SlideX
        implicitWidth: tipBox.width
        implicitHeight: tipBox.height
        color: "transparent"

        function tipX() {
            if (!root.hoverWin) return 0;
            const l = root.wins.slice(0, root.shown);
            for (let i = 0; i < l.length; i++) if (l[i].address === root.hoverWin.address) return i * (root.cell + Theme.s1) + root.cell / 2;
            return 0;
        }

        Rectangle {
            id: tipBox
            width: Math.min(420, tipText.implicitWidth + Theme.s3 * 2)
            height: tipText.implicitHeight + Theme.s2 * 2
            radius: Theme.rSm
            color: Theme.panelBg
            border.width: 1
            border.color: Theme.panelBorder
            Text {
                id: tipText
                anchors { fill: parent; leftMargin: Theme.s3; rightMargin: Theme.s3 }
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                maximumLineCount: 1
                textFormat: Text.PlainText
                text: root.hoverWin ? (root.hoverWin.title !== "" ? root.hoverWin.title : root.hoverWin.cls) : ""
                font.family: Theme.fontUi
                font.pixelSize: Theme.fsBase
                color: Theme.text
            }
        }
    }
}
