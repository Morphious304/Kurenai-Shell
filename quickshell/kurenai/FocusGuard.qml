pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Keeps a panel from undoing a workspace switch.
//
// Why this exists (read from Hyprland's source, 0.57):
//   * Every KURENAI panel is a layer surface with exclusive keyboard focus while it is open. While one exists,
//     Hyprland refuses to give keyboard focus to a window ("Refusing a keyboard focus to a window because of an
//     exclusive ls", FocusState.cpp). A workspace switch still happens, but Hyprland's idea of "the focused window"
//     stays the old one, on the old workspace.
//   * When the panel goes away, Hyprland re-focuses its last window (CInputManager::refocusLastWindow). That window
//     is the old one, so you are pulled back to the workspace you left.
//   * The same refusal means a "focus this window / go to this workspace" sent in the same instant that a panel
//     closes is thrown away or undone.
//
// What this does about it (it never touches Hyprland's config):
//   run(fn, ws)   used by the overview: close first, send the dispatch ~90 ms later (the exclusive grab is gone by
//                 then), and re-send it (at most 3 times) if Hyprland puts you back where you were.
//   any panel     when the last panel closes, if Hyprland moved you back to the workspace you had when the panel
//                 opened (and you were somewhere else when it closed), go to the workspace you were on at close.
//                 It only watches for about half a second, and only reacts to that one symptom (being put back on the workspace the
//                 panel was opened from); a switch you make yourself to any other workspace is never undone.
Singleton {
    id: root

    // ---- what we know -------------------------------------------------------------------------------------------
    readonly property int currentWs: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 0

    property int wsAtOpen: 0         // workspace when the first panel opened
    property int wsAtClose: 0        // workspace when the last panel closed
    property int hold: 0             // workspace the overview wants (0 = none)
    property var redo: null          // the overview's dispatch, to send again
    property int tries: 0
    property int ticks: 0

    readonly property bool panelUp: UiState.anyOpen
    onPanelUpChanged: {
        if (panelUp) {
            wsAtOpen = currentWs;
            watch.stop();
        } else {
            wsAtClose = currentWs;
            hold = 0; redo = null; tries = 0; ticks = 0;
            watch.restart();
        }
    }

    // ---- the overview's dispatch, after the panel let go --------------------------------------------------------
    function run(fn, ws) {
        redo = fn;
        hold = ws > 0 ? ws : 0;
        tries = 0;
        ticks = 0;
        send.restart();
        watch.restart();
    }
    Timer {
        id: send
        interval: 90
        onTriggered: if (root.redo) root.redo()
    }

    // ---- watch for the pull-back --------------------------------------------------------------------------------
    // every 120 ms for ~0.6 s after the last panel closed
    Timer {
        id: watch
        interval: 120
        repeat: true
        onTriggered: {
            root.ticks++;
            if (root.ticks > 5) { stop(); root.hold = 0; root.redo = null; return; }       // ~0.6 s, then it stands down
            if (UiState.anyOpen) { stop(); return; }                       // something opened again: not our business
            if (send.running) return;                                      // the dispatch has not been sent yet
            const cur = root.currentWs;
            if (cur <= 0) return;

            if (root.hold > 0) {
                // the overview asked for `hold`: if Hyprland put us back where we were, ask again (3 times at most).
                // Anywhere else is you: a switch you made yourself is left alone.
                if (cur !== root.hold && cur === root.wsAtOpen && root.redo && root.tries < 3) { root.tries++; root.redo(); }
                return;
            }
            // a plain panel: pulled back to where it was opened from, although it was closed somewhere else
            if (root.redo === null && cur === root.wsAtOpen && root.wsAtClose > 0 && root.wsAtClose !== root.wsAtOpen && root.tries < 3) {
                root.tries++;
                Compositor.focusWorkspace(root.wsAtClose);
            }
        }
    }
}
