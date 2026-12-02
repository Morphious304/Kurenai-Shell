pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// The window model behind the workspace overview, the hover preview and the window strip in the bar.
//
// Quickshell only fills in a window's class, position and size when it asks Hyprland for the window list (`j/clients`),
// and it does that once at start. So this file asks again (debounced) whenever a window event arrives, and rebuilds one
// plain list, `windows`, that every view reads. Nothing here writes to Hyprland except focusWindow().
//
//   Wm.windows              every window: { t, address, title, cls, wsId, wsName, special, monId, x, y, w, h,
//                                           floating, fullscreen, rank, urgent, focused, pinned }
//   Wm.on(wsId)             windows of one workspace, in the order they were opened
//   Wm.focusWindow(win, keep)  focus it (this also switches to its workspace); `keep` {x, y}: put the pointer back there
//   Wm.refreshNow()         ask Hyprland again right now (the overview does this when it opens)
//   Wm.iconName(win)        icon name for a window's class ("" = none found: draw a letter tile)
Singleton {
    id: root

    property var windows: []

    readonly property string activeAddress: Hyprland.activeToplevel ? Hyprland.activeToplevel.address : ""

    // ---- rebuild: coalesced, so a burst of events costs one pass ---------------------------------------------
    function touch() { rebuildTimer.restart(); }
    Timer { id: rebuildTimer; interval: 25; onTriggered: root._build() }

    function _num(v, d) { return (typeof v === "number" && isFinite(v)) ? v : d; }

    function _build() {
        const list = Hyprland.toplevels.values;
        const act = root.activeAddress;
        // Quickshell learns the active window only from events, so right after the shell starts there is none:
        // then the window you used last (focus history 0) on the workspace you are on stands in for it.
        const fws = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 0;
        const out = [];
        for (let i = 0; i < list.length; i++) {
            const t = list[i];
            const o = t.lastIpcObject || {};
            // a window that Hyprland has not described yet (just opened, before the next j/clients) has no class
            const ws = t.workspace;
            const wsId = ws ? ws.id : _num(o.workspace ? o.workspace.id : undefined, 0);
            // lists inside lastIpcObject are list-like objects, not JS arrays (Array.isArray is false): read them by index
            const at = (o.at && o.at.length >= 2) ? o.at : [0, 0];
            const sz = (o.size && o.size.length >= 2) ? o.size : [0, 0];
            if (o.mapped === false) continue;            // not on screen (e.g. still being set up)
            out.push({
                t: t,
                address: t.address,
                title: t.title || "",
                cls: o["class"] || o.initialClass || "",
                wsId: wsId,
                wsName: ws ? ws.name : "",
                special: wsId < 0,
                monId: _num(o.monitor, -1),
                x: _num(at[0], 0), y: _num(at[1], 0),
                w: _num(sz[0], 0), h: _num(sz[1], 0),
                floating: o.floating === true,
                fullscreen: _num(o.fullscreen, 0) > 0,
                rank: _num(o.focusHistoryID, 99),         // 0 = the window you used last
                urgent: t.urgent === true,
                focused: act !== "" ? t.address === act : (_num(o.focusHistoryID, 99) === 0 && wsId === fws),
                pinned: o.pinned === true
            });
        }
        windows = out;
    }

    function on(wsId) {
        const out = [];
        for (let i = 0; i < windows.length; i++) if (windows[i].wsId === wsId) out.push(windows[i]);
        return out;
    }

    function specials() {
        const out = [];
        for (let i = 0; i < windows.length; i++) if (windows[i].special) out.push(windows[i]);
        return out;
    }

    function count(wsId) {
        let n = 0;
        for (let i = 0; i < windows.length; i++) if (windows[i].wsId === wsId) n++;
        return n;
    }

    // ---- ask Hyprland again ---------------------------------------------------------------------------------
    function refreshNow() {
        Hyprland.refreshToplevels();
        Hyprland.refreshWorkspaces();
        Hyprland.refreshMonitors();
    }
    Timer { id: refreshTimer; interval: 70; onTriggered: root.refreshNow() }

    // Events that change what a window is or where it is. (Title changes are already tracked by Quickshell itself.)
    readonly property var _events: ({
        "openwindow": 1, "closewindow": 1, "movewindowv2": 1, "activewindowv2": 1, "changefloatingmode": 1,
        "fullscreen": 1, "workspacev2": 1, "moveworkspacev2": 1, "createworkspacev2": 1, "destroyworkspacev2": 1,
        "focusedmonv2": 1, "configreloaded": 1, "pin": 1, "togglegroup": 1, "moveintogroup": 1, "moveoutofgroup": 1
    })
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (root._events[event.name]) refreshTimer.restart(); }
        function onActiveToplevelChanged() { root.touch(); }
        function onFocusedWorkspaceChanged() { root.touch(); }
    }
    Connections { target: Hyprland.toplevels; function onValuesChanged() { root.touch(); } }
    Connections { target: Hyprland.workspaces; function onValuesChanged() { root.touch(); } }

    // every window's own changes (class/position arrive in lastIpcObject)
    Instantiator {
        model: Hyprland.toplevels
        delegate: QtObject {
            required property var modelData
            property var link: Connections {
                target: modelData
                function onLastIpcObjectChanged() { root.touch(); }
                function onTitleChanged() { root.touch(); }
                function onWorkspaceChanged() { root.touch(); }
                function onUrgentChanged() { root.touch(); }
            }
        }
    }

    // While something that shows window positions is on screen, keep them fresh (a mouse-resize emits no event).
    property int watchers: 0
    Timer {
        interval: 800
        repeat: true
        running: root.watchers > 0
        onTriggered: root.refreshNow()
    }

    Component.onCompleted: { refreshNow(); touch(); }

    // ---- actions ----------------------------------------------------------------------------------------------
    // Hyprland's focus-window dispatch always moves the pointer to the middle of that window (Actions::focus calls
    // window->warpCursor(); only cursor:no_warps turns that off). For a click or a hover on the bar that would throw the
    // pointer off the bar, so you could never sweep across the icons. So the bar passes `keep` = where the pointer is
    // ({ x, y } in layout pixels) and it is put back right after.
    property var _keep: null
    Timer {
        id: keepTimer
        interval: 30
        onTriggered: {
            const k = root._keep;
            root._keep = null;
            if (!k) return;
            const x = Math.round(Number(k.x)), y = Math.round(Number(k.y));
            if (!isFinite(x) || !isFinite(y)) return;
            if (Hyprland.usingLua) Hyprland.dispatch(`hl.dsp.cursor.move({ x = ${x}, y = ${y} })`);
            else Hyprland.dispatch(`movecursor ${x} ${y}`);
        }
    }

    function focusWindow(win, keep) {
        if (!win || !win.address) return;
        const a = String(win.address).replace(/[^0-9a-fA-F]/g, "");     // an address is hex; nothing else is ever sent
        if (a === "") return;
        if (Hyprland.usingLua) Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${a}" })`);
        else Hyprland.dispatch(`focuswindow address:0x${a}`);
        if (keep) { _keep = keep; keepTimer.restart(); }
    }

    // the current record of a window (a copy kept from earlier can be out of date)
    function fresh(win) {
        if (!win) return null;
        for (let i = 0; i < windows.length; i++) if (windows[i].address === win.address) return windows[i];
        return null;
    }

    // show / hide a special workspace (the scratchpad). `name` is "special:magic" or "magic".
    function toggleSpecial(name) {
        const n = String(name || "").replace(/^special:/, "").replace(/[^A-Za-z0-9_.-]/g, "");
        if (Hyprland.usingLua) Hyprland.dispatch(`hl.dsp.workspace.toggle_special("${n}")`);
        else Hyprland.dispatch(`togglespecialworkspace ${n}`);
    }

    // ---- icons -------------------------------------------------------------------------------------------------
    // A Hyprland class is usually the desktop entry id, or its StartupWMClass. Ask Quickshell's own lookup; fall back to
    // the class itself (many themes ship an icon of that name). Cached: the answer does not change while the shell runs
    // except when apps are installed, which clears it.
    property var _iconCache: ({})
    function iconName(win) {
        if (!win) return "";
        const c = win.cls || "";
        if (c === "") return "";
        const hit = _iconCache[c];
        if (hit !== undefined) return hit;
        let name = "";
        try {
            const e = DesktopEntries.heuristicLookup(c);
            if (e && e.icon) name = e.icon;
        } catch (err) { name = ""; }
        if (name === "") name = c.toLowerCase();
        _iconCache[c] = name;
        return name;
    }
    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { root._iconCache = ({}); root.touch(); }
    }
}
