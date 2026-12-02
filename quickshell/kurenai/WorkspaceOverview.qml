import QtQuick
import Quickshell
import Quickshell.Hyprland

// The workspace overview: every workspace as a small copy of the screen, with its windows in place.
//
//   open     SUPER + O  (or the bar's workspace dots: middle-click)    qs -c kurenai ipc call overview toggle
//   type     filters windows by app name or title; the matching windows stay lit, the rest fade
//   digits   1 to 99: go to that workspace (it is created if it does not exist), like your SUPER+H picker
//   keys     arrows / Tab move   Enter go   Esc close   click a window to focus it, click a screen to go to its workspace
//
// Windows on the workspace you are on are live video; the others are one still picture taken when this opened, or
// their icon where Hyprland will not hand over a picture (Settings > Workspaces > "Live overview" switches video off).
PanelOverlay {
    id: root

    open: UiState.overviewOpen
    place: "top-center"
    docked: false
    topFraction: 0.07
    layerName: "kurenai-overview"
    onDismissed: UiState.overviewOpen = false

    // ---- what is shown --------------------------------------------------------------------------------------
    readonly property string query: input.text.trim().toLowerCase()
    readonly property var tokens: query === "" ? [] : query.split(/\s+/)
    readonly property bool numeric: /^[0-9]{1,2}$/.test(query)
    readonly property int number: numeric ? parseInt(query, 10) : -1
    readonly property bool textMode: query !== "" && !numeric

    function allIds() {
        const set = ({ "1": true, "2": true, "3": true, "4": true, "5": true });
        const l = Hyprland.workspaces.values;
        for (let i = 0; i < l.length; i++) if (l[i].id > 0) set[l[i].id] = true;
        return Object.keys(set).map(Number).sort((a, b) => a - b);
    }
    function specialIds() {
        const seen = ({}), out = [];
        const sp = Wm.specials();
        for (let i = 0; i < sp.length; i++) if (!seen[sp[i].wsId]) { seen[sp[i].wsId] = true; out.push(sp[i].wsId); }
        return out;
    }
    function isHit(w) {
        const hay = ((w.cls || "") + " " + (w.title || "") + " " + (w.wsId > 0 ? "ws" + w.wsId : "scratchpad")).toLowerCase();
        for (let i = 0; i < tokens.length; i++) if (hay.indexOf(tokens[i]) < 0) return false;
        return true;
    }

    // { ids: [workspace ids shown], hits: { address: true } | null }
    readonly property var view: {
        const w = Wm.windows;                     // re-evaluate when windows change
        let ids = allIds().concat(specialIds());
        if (numeric) {
            const n = number;
            ids = ids.filter(id => id > 0 && String(id).indexOf(String(n)) === 0);
            if (n >= 1 && n <= 99 && ids.indexOf(n) < 0) ids.push(n);
            ids.sort((a, b) => a - b);
            if (n >= 1 && n <= 99) { const i = ids.indexOf(n); ids.splice(i, 1); ids.unshift(n); }   // exact number first
            return { ids: ids, hits: null };
        }
        if (textMode) {
            const hits = ({}), keep = [];
            for (let i = 0; i < ids.length; i++) {
                let any = false;
                const ws = Wm.on(ids[i]);
                for (let j = 0; j < ws.length; j++) if (isHit(ws[j])) { hits[ws[j].address] = true; any = true; }
                if (any) keep.push(ids[i]);
            }
            return { ids: keep, hits: hits };
        }
        return { ids: ids, hits: null };
    }

    // what the keyboard walks over: workspaces, or (while searching) the matching windows
    readonly property var targets: {
        const v = view, out = [];
        if (!textMode || !v.hits) { for (let i = 0; i < v.ids.length; i++) out.push({ ws: v.ids[i], win: null }); return out; }
        for (let i = 0; i < v.ids.length; i++) {
            const ws = Wm.on(v.ids[i]);
            for (let j = 0; j < ws.length; j++) if (v.hits && v.hits[ws[j].address]) out.push({ ws: v.ids[i], win: ws[j] });
        }
        return out;
    }

    property int sel: 0
    onTargetsChanged: if (sel >= targets.length) sel = Math.max(0, targets.length - 1)
    onQueryChanged: sel = 0
    readonly property var cur: (sel >= 0 && sel < targets.length) ? targets[sel] : null

    // Close first, then send the dispatch: while this panel holds the keyboard, Hyprland refuses to focus a window and
    // would pull a workspace switch back when the panel goes away (see FocusGuard.qml).
    function go(t) {
        if (!t) return;
        UiState.overviewOpen = false;
        if (t.win) {
            const w = t.win;
            FocusGuard.run(() => Wm.focusWindow(w), w.wsId);
            return;
        }
        if (t.ws < 0) {
            const w = Wm.on(t.ws), n = w.length ? w[0].wsName : "";
            FocusGuard.run(() => Wm.toggleSpecial(n), 0);
            return;
        }
        const id = t.ws;
        FocusGuard.run(() => Compositor.focusWorkspace(id), id);
    }
    function move(d) {
        if (targets.length === 0) return;
        sel = Math.max(0, Math.min(targets.length - 1, sel + d));
        Qt.callLater(reveal);
    }
    function reveal() {
        if (!cur) return;
        const idx = view.ids.indexOf(cur.ws);
        const item = idx >= 0 ? rep.itemAt(idx) : null;
        if (!item) return;
        const top = item.y, bottom = item.y + item.height + Theme.s2;
        if (top < scroller.contentY) scroller.contentY = Math.max(0, top - Theme.s2);
        else if (bottom > scroller.contentY + scroller.height) scroller.contentY = Math.min(scroller.contentHeight - scroller.height, bottom - scroller.height);
    }

    // ---- life cycle ---------------------------------------------------------------------------------------------
    onOpenChanged: {
        if (open) {
            input.text = "";
            sel = 0;
            scroller.contentY = 0;
            Wm.watchers++;
            Wm.refreshNow();
            // start on the workspace you are on
            Qt.callLater(() => {
                input.forceActiveFocus();
                const f = Hyprland.focusedWorkspace;
                const i = f ? view.ids.indexOf(f.id) : -1;
                sel = i >= 0 ? i : 0;
                reveal();
            });
        } else {
            Wm.watchers = Math.max(0, Wm.watchers - 1);
        }
    }

    // ---- geometry -----------------------------------------------------------------------------------------------
    readonly property real screenW: screen ? screen.width : 1920
    readonly property real screenH: screen ? screen.height : 1080
    readonly property int cols: Math.max(1, Math.min(6, Config.overviewColumns))
    readonly property real wantCard: Math.max(140, Math.min(480, Config.overviewCardWidth))
    readonly property real panelW: Math.min(screenW - 2 * Theme.popupMargin, cols * wantCard + (cols - 1) * Theme.s4 + 2 * Theme.s4)
    readonly property real cardW: Math.floor((panelW - 2 * Theme.s4 - (cols - 1) * Theme.s4) / cols)
    readonly property real maxPanelH: screenH * 0.86

    Surface {
        id: panel
        width: root.panelW
        // top margin + search + gap + screens + gap + hint + bottom margin
        height: Math.min(root.maxPanelH, (Theme.s3 + 2) + header.height + Theme.s3 + scroller.contentHeight + Theme.s2 + hint.height + Theme.s3)

        // ---- search -----------------------------------------------------------------------------------------
        Rectangle {
            id: header
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.s3; topMargin: Theme.s3 + 2 }
            height: 40
            radius: Theme.rMd
            color: Theme.surface
            border.width: 1
            border.color: input.activeFocus ? Theme.accent : Theme.border
            Behavior on border.color { ColorAnimation { duration: Theme.durFast } }

            Text {
                id: glyph
                anchors { left: parent.left; leftMargin: Theme.s3; verticalCenter: parent.verticalCenter }
                text: Theme.icons.search
                font.family: Theme.fontIcon
                font.pixelSize: Theme.fsIcon
                color: input.activeFocus ? Theme.accentText : Theme.muted
            }

            TextInput {
                id: input
                anchors { left: glyph.right; right: count.left; leftMargin: Theme.s3; rightMargin: Theme.s3; verticalCenter: parent.verticalCenter }
                font.family: Theme.fontUi
                font.pixelSize: Theme.fsBase + 2
                color: Theme.text
                selectionColor: Theme.accent
                selectedTextColor: Theme.inkOnAccent
                cursorDelegate: Rectangle { width: 2; color: Theme.accent }
                clip: true
                focus: true

                Keys.onPressed: e => {
                    const ctrl = e.modifiers & Qt.ControlModifier;
                    const grid = !root.textMode;
                    if (e.key === Qt.Key_Right || (ctrl && e.key === Qt.Key_L)) { root.move(1); e.accepted = true; }
                    else if (e.key === Qt.Key_Left || (ctrl && e.key === Qt.Key_H)) { root.move(-1); e.accepted = true; }
                    else if (e.key === Qt.Key_Down || (ctrl && (e.key === Qt.Key_N || e.key === Qt.Key_J))) { root.move(grid ? root.cols : 1); e.accepted = true; }
                    else if (e.key === Qt.Key_Up || (ctrl && (e.key === Qt.Key_P || e.key === Qt.Key_K))) { root.move(grid ? -root.cols : -1); e.accepted = true; }
                    else if (e.key === Qt.Key_Tab) { root.move(1); e.accepted = true; }
                    else if (e.key === Qt.Key_Backtab) { root.move(-1); e.accepted = true; }
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { root.go(root.cur); e.accepted = true; }
                }

                Text {
                    visible: input.text === ""
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    elide: Text.ElideRight
                    text: "Search windows, or type a workspace number (1 to 99)"
                    font: input.font
                    color: Theme.muted
                }
            }

            Text {
                id: count
                anchors { right: parent.right; rightMargin: Theme.s3; verticalCenter: parent.verticalCenter }
                text: root.textMode ? (root.targets.length + (root.targets.length === 1 ? " window" : " windows"))
                                    : (root.numeric ? "go to " + (root.number >= 1 && root.number <= 99 ? root.number : "?") : "")
                font.family: Theme.fontMono
                font.pixelSize: Theme.fsSmall
                color: Theme.muted
            }
        }

        // ---- the screens --------------------------------------------------------------------------------------
        Flickable {
            id: scroller
            anchors {
                top: header.bottom; topMargin: Theme.s3
                left: parent.left; right: parent.right
                bottom: hint.top; bottomMargin: Theme.s2
                leftMargin: Theme.s4; rightMargin: Theme.s4
            }
            contentWidth: width
            contentHeight: flow.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick

            Flow {
                id: flow
                width: scroller.width
                spacing: Theme.s4

                Repeater {
                    id: rep
                    model: ScriptModel { values: root.view.ids }
                    delegate: WorkspaceCard {
                        id: card
                        required property int modelData
                        required property int index
                        wsId: modelData
                        cardWidth: root.cardW
                        footer: true
                        capture: root.visible
                        // live video only where the workspace is on screen right now; the rest are one still frame
                        live: Config.overviewLive && root.open && !!ws && ws.active
                        selected: !!root.cur && root.cur.ws === modelData && !root.cur.win
                        hotAddress: (root.cur && root.cur.win && root.cur.ws === modelData) ? root.cur.win.address : ""
                        matches: root.view.hits
                        onChosen: root.go({ ws: modelData, win: null })
                        onWindowChosen: win => root.go({ ws: modelData, win: win })
                    }
                }
            }

            // nothing matched
            Text {
                visible: root.view.ids.length === 0
                anchors.centerIn: parent
                text: root.textMode ? "No window matches \"" + root.query + "\"" : "No workspaces"
                font.family: Theme.fontUi
                font.pixelSize: Theme.fsBase + 1
                color: Theme.muted
            }
        }

        Text {
            id: hint
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: Theme.s4; rightMargin: Theme.s4; bottomMargin: Theme.s3 }
            height: 16
            elide: Text.ElideRight
            text: "Enter go    arrows / Tab move    type to search    1 to 99 jump    Esc close"
            font.family: Theme.fontUi
            font.pixelSize: Theme.fsSmall
            color: Theme.muted
        }
    }
}
