pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Icon names -> something an Image can show.
//
// Quickshell.iconPath() looks in ONE icon theme (the one Qt is set to; hicolor when no Qt theme is set for the shell) and,
// when it finds nothing, hands back the magenta/black "missing" checkerboard. Rofi searches every installed theme, so an
// icon that only Adwaita / elementary / Papirus ships showed in Rofi but not here.
//
// So: ask Qt first (check = true returns "" instead of the checkerboard). For the names Qt does not know, ask the helper
// `kurenai-icons` ONCE (a few names per call, results kept for the session) which searches every installed theme.
// Still nothing: source() stays "" and the caller draws its own letter tile. It never returns the checkerboard.
//
// Read-only: the helper only lists files. If it is not installed the launcher behaves as it did before (letter tiles).
Singleton {
    id: root

    property var files: ({})       // icon name -> file path found by the helper, or "" = searched, nothing anywhere
    readonly property string helper: Quickshell.env("HOME") + "/.local/bin/kurenai-icons"
    // bookkeeping that must NOT be a binding dependency (it is changed while a binding is being evaluated)
    readonly property var _s: ({ queue: [], asked: ({}), batch: [] })

    // What to put in Image.source for this icon name; "" when there is nothing to show.
    function source(name) {
        if (!name) return "";
        const n = String(name);
        if (n.charAt(0) === "/") return "file://" + n;            // an absolute path in the desktop entry
        const hit = files[n];                                    // read first: bindings that call this re-run when `files` is replaced
        if (hit) return "file://" + hit;
        const p = Quickshell.iconPath(n, true);
        if (p !== "") return p;
        if (hit === undefined && !_s.asked[n]) {
            _s.asked[n] = true;
            _s.queue.push(n);
            Qt.callLater(flush);                                 // coalesces a whole screenful of rows into one call
        }
        return "";
    }

    function flush() {
        if (proc.running || _s.queue.length === 0) return;
        _s.batch = _s.queue.splice(0, 40);
        const cmd = [helper];
        if (Config.iconTheme !== "") cmd.push("--theme", Config.iconTheme);
        proc.command = cmd.concat(["--"], _s.batch);
        proc.running = true;
    }

    function _apply(text) {
        const next = Object.assign({}, files);
        const lines = String(text || "").split("\n");
        for (let i = 0; i < lines.length; i++) {
            const t = lines[i].indexOf("\t");
            if (t <= 0) continue;
            const p = lines[i].substring(t + 1);
            if (p.charAt(0) === "/") next[lines[i].substring(0, t)] = p;
        }
        for (let i = 0; i < _s.batch.length; i++)
            if (next[_s.batch[i]] === undefined) next[_s.batch[i]] = "";   // asked, nothing found: do not ask again
        _s.batch = [];
        files = next;                                                      // a new object, so bindings re-evaluate
    }

    // Whichever of "output finished" and "process exited" comes first, the batch is applied exactly once, then the next one starts.
    function _done(code) {
        if (_s.batch.length > 0) {
            if (code !== 0)
                console.warn("kurenai-icons exited with " + code + " (is it installed? run install.sh); the launcher shows letter tiles for icons Qt cannot find");
            _apply(code === 0 ? out.text : "");
        }
        flush();
    }

    Process {
        id: proc
        stdout: StdioCollector { id: out; onStreamFinished: root._apply(text) }
        stderr: StdioCollector {}
        onExited: (code, status) => Qt.callLater(root._done, code)
    }
}
