pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The exit screen's brain: runs the `kurenai-exit` helper, reads what it prints, and keeps the state ExitScreen.qml draws.
// This file decides nothing about closing apps; the helper does that (and is tested on its own). Here: parse, keep state, and
// pass Cancel / Force quit on to it.
//
//   qs -c kurenai ipc call exit start logout|reboot|poweroff|test     (kurenai-session does this)
//
// The helper's output is documented at the top of bin/kurenai-exit.
Singleton {
    id: root

    readonly property string engine: Quickshell.env("HOME") + "/.local/bin/kurenai-exit"
    readonly property int forceAfter: 8        // seconds before "Force quit" can be pressed

    property string kind: ""                   // logout | reboot | poweroff | test ("" = nothing going on)
    property string phase: "idle"              // idle | closing | waiting | finishing | cancelled | failed
    property var apps: []                      // [{ addr, cls, name, state: open | gone | new }]
    property int gone: 0
    property int total: 0
    property string error: ""
    property bool shown: false                 // the screen is up
    property bool ended: false                 // the helper has said DONE
    property bool committed: false             // the final command has been started: there is no way back
    property bool stuck: false                 // committed, but the session did not end after a while: allow closing the screen
    property int elapsed: 0                    // seconds since the screen came up

    readonly property bool active: shown || proc.running
    readonly property bool preview: kind === "test"
    // an app is asking you something (or is slow): the full screen steps aside so you can reach it
    readonly property bool compact: shown && phase === "waiting"
    readonly property int forceIn: Math.max(0, forceAfter - elapsed)
    readonly property bool canForce: shown && !committed && (phase === "closing" || phase === "waiting") && forceIn === 0
    readonly property bool canCancel: shown && (!committed || stuck)
    readonly property int openCount: {
        let n = 0;
        for (let i = 0; i < apps.length; i++) if (apps[i].state !== "gone") n++;
        return n;
    }

    // ---- words ---------------------------------------------------------------------------------------------------
    readonly property string title: {
        if (phase === "failed") return kind === "reboot" ? "Couldn't restart" : kind === "poweroff" ? "Couldn't shut down" : "Couldn't log out";
        if (preview) return "Exit screen preview";
        if (kind === "reboot") return "Restarting…";
        if (kind === "poweroff") return "Shutting down…";
        return "Logging out…";
    }

    function _firstName(state) {
        for (let i = 0; i < apps.length; i++) if (apps[i].state === state) return apps[i].name;
        return "";
    }
    function _countState(state) {
        let n = 0;
        for (let i = 0; i < apps.length; i++) if (apps[i].state === state) n++;
        return n;
    }

    readonly property string line: {
        if (phase === "failed") return error !== "" ? error : "Nothing was changed.";
        if (phase === "cancelled") return "Cancelled";
        if (phase === "finishing") {
            if (preview) return "That is how it looks. Nothing was closed.";
            if (stuck) return "The session did not end. You can close this screen.";
            return total > 0 ? "All apps closed" : "Nothing to close";
        }
        const nNew = _countState("new");
        const nOpen = _countState("open");
        if (nNew > 0) {
            const more = nNew + nOpen > 1 ? " \u00B7 " + (nNew + nOpen - 1) + " more" : "";
            return _firstName("new") + " is asking you something" + more;
        }
        if (phase === "waiting") {
            const more = nOpen > 1 ? " \u00B7 " + (nOpen - 1) + " more" : "";
            return _firstName("open") + " has not closed yet" + more;
        }
        if (nOpen === 0) return "Closing…";
        return "Closing " + _firstName("open") + (nOpen > 1 ? " · " + nOpen + " apps left" : "");
    }

    // ---- names ---------------------------------------------------------------------------------------------------
    function prettyName(cls) {
        if (!cls || cls === "?") return "An app";
        try {
            const e = DesktopEntries.heuristicLookup(cls);
            if (e && e.name) return e.name;
        } catch (err) { }
        const last = String(cls).split(".").pop();            // org.gnome.Nautilus -> Nautilus
        return last.charAt(0).toUpperCase() + last.slice(1);
    }

    // ---- control -------------------------------------------------------------------------------------------------
    // Returns what `qs ipc call exit start` prints; kurenai-session reads it: "ok" or "busy".
    function begin(k) {
        if (["logout", "reboot", "poweroff", "test"].indexOf(k) < 0) return "unavailable";
        if (active) return "busy";
        UiState.closeAll();
        kind = k; phase = "closing"; apps = []; gone = 0; total = 0; error = "";
        ended = false; committed = false; stuck = false; elapsed = 0;
        shown = true;
        proc.command = [engine, "run", k];
        proc.running = true;
        return "ok";
    }

    function cancel() {
        if (!canCancel) return;
        if (committed || ended || !proc.running) { hide(); return; }
        Quickshell.execDetached([engine, "cancel"]);
        cancelGuard.restart();                 // the helper answers with DONE cancelled; if it does not, stop it ourselves
    }

    function force() {
        if (!canForce) return;
        Quickshell.execDetached([engine, "force"]);
    }

    // Force quit can lose unsaved work, so it takes two presses (the second within 4 s)
    property bool forceArmed: false
    function forceClick() {
        if (!canForce) return;
        if (!forceArmed) { forceArmed = true; armTimer.restart(); return; }
        forceArmed = false;
        force();
    }
    Timer { id: armTimer; interval: 4000; onTriggered: root.forceArmed = false }

    // Esc: leave the screen the way the Cancel button does
    function dismiss() { cancel(); }

    function hide() {
        shown = false;
        resetTimer.restart();
    }

    Timer { id: cancelGuard; interval: 3000; onTriggered: { if (root.shown && !root.ended) { proc.signal(15); root.hide(); } } }
    // keep the state for the fade-out, then clear it
    Timer {
        id: resetTimer
        interval: 500
        onTriggered: {
            if (root.shown || proc.running) return;
            root.kind = ""; root.phase = "idle"; root.apps = []; root.error = ""; root.gone = 0; root.total = 0;
        }
    }
    Timer { id: tick; interval: 1000; repeat: true; running: root.shown; onTriggered: root.elapsed++ }
    Timer { id: stuckTimer; interval: 20000; onTriggered: root.stuck = true }
    // the preview ends by itself, a moment after the "all closed" state
    Timer { id: previewEnd; interval: 1400; onTriggered: root.hide() }

    // ---- reading the helper -----------------------------------------------------------------------------------------
    property var _tmp: null

    function _line(l) {
        const f = String(l).split("\t");
        if (f[0] === "BEGIN") { _tmp = { phase: phase, gone: 0, total: 0, apps: [] }; return; }
        if (f[0] === "DONE") { _done(f[1] || "", f[2] || ""); return; }
        if (_tmp === null) return;
        switch (f[0]) {
        case "PHASE": _tmp.phase = f[1] || _tmp.phase; break;
        case "COUNT": _tmp.gone = parseInt(f[1]) || 0; _tmp.total = parseInt(f[2]) || 0; break;
        case "APP": _tmp.apps.push({ addr: f[1] || "", cls: f[2] || "", state: f[3] || "open", name: prettyName(f[2]) }); break;
        case "END":
            phase = _tmp.phase; gone = _tmp.gone; total = _tmp.total; apps = _tmp.apps;
            _tmp = null;
            break;
        }
    }

    function _done(result, why) {
        ended = true;
        if (result === "finished") {
            if (preview) { previewEnd.restart(); return; }
            committed = true;                  // from here the session ends by itself; the screen stays until it does
            stuckTimer.restart();
        } else if (result === "cancelled") {
            hide();
        } else {
            phase = "failed";
            error = why !== "" ? why : "Nothing was changed.";
        }
    }

    Process {
        id: proc
        stdout: SplitParser { onRead: data => root._line(data) }
        // the helper never writes anything useful to stderr; if it dies without saying DONE, say so on the screen
        onRunningChanged: {
            if (!running && root.shown && !root.ended) {
                root.ended = true;
                if (root.phase !== "cancelled") {
                    root.phase = "failed";
                    root.error = "The exit helper stopped (is kurenai-exit installed in ~/.local/bin?). Nothing was powered off.";
                }
            }
        }
    }
}
