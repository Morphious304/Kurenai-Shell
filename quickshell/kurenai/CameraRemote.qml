import QtQuick
import Quickshell
import Quickshell.Io

// The top of the Camera panel. App closed: the "Open camera" button. App open: its shutter, Photo / Video
// and "Show window", so it can be used from here. Everything goes through `kurenai-camera control ...`,
// which asks the running app over IPC; the shell never touches the camera device.
// It asks once a second, and only while `active` (the panel is open).
Column {
    id: remote
    spacing: Theme.s2

    property bool active: false
    signal done()                   // the panel should close

    property bool running: false    // the app is open
    property bool linked: false     // ... and answers
    property string phase: ""       // starting nocamera ready countdown recording paused finishing busy
    property string mode: "photo"
    property int seconds: 0
    property bool outdated: false   // the installed launcher has no "control"
    readonly property bool recording: phase === "recording" || phase === "paused"

    function clock(t) { return String(Math.floor(t / 60)).padStart(2, "0") + ":" + String(t % 60).padStart(2, "0"); }
    function read(text) {
        const r = {};
        for (const line of text.split("\n")) {
            const i = line.indexOf("=");
            if (i > 0) r[line.slice(0, i)] = line.slice(i + 1);
        }
        if (!r.result) return;
        outdated = r.result === "old";
        running = r.running === "1";
        linked = running && r.state !== undefined;
        if (linked) { phase = r.state; mode = r.mode; seconds = Number(r.seconds); }
    }
    function send(verb) {
        if (action.running) return;
        action.command = ["sh", "-c", launcher, "sh", verb];
        action.running = true;
    }
    onActiveChanged: if (!active) { running = false; linked = false; }

    // ~/.local/bin is not always on this shell's PATH; an older launcher would treat "control" as "open the app",
    // so it is checked for the subcommand first
    readonly property string launcher: 'k=$(command -v kurenai-camera || echo "$HOME/.local/bin/kurenai-camera"); '
        + '[ -x "$k" ] || { echo result=notinstalled; exit 0; }; '
        + 'grep -q "^  control)" "$k" || { echo result=old; exit 0; }; exec "$k" control "$@"'

    Process {
        id: poll
        command: ["sh", "-c", remote.launcher, "sh", "status"]
        stdout: StdioCollector { onStreamFinished: if (remote.active) remote.read(text) }
    }
    Process {
        id: action
        stdout: StdioCollector { onStreamFinished: if (remote.active) remote.read(text) }
    }
    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true
        running: remote.active
        onTriggered: poll.running = true
    }

    // ---- app closed: open it -------------------------------------------------------------------
    Btn {
        visible: !remote.running
        width: parent.width
        height: 44
        center: true
        checked: true
        icon: Theme.icons.camera
        text: "Open camera"
        onClicked: { System.openCamera(); remote.done(); }
    }

    // ---- app open: use it from here ------------------------------------------------------------
    Btn {                           // the shutter, same as Space in the app
        visible: remote.running && remote.linked
        width: parent.width
        height: 44
        center: true
        checked: true
        enabled: ["ready", "countdown", "recording", "paused"].indexOf(remote.phase) >= 0
        icon: Theme.icons.camera
        text: remote.recording ? "Stop recording"
            : remote.phase === "countdown" ? "Cancel timer (" + remote.seconds + ")"
            : remote.phase === "starting" ? "Camera is starting"
            : remote.phase === "nocamera" ? "No camera found"
            : remote.phase === "finishing" ? "Finishing video"
            : remote.mode === "video" ? "Record" : "Take photo"
        onClicked: remote.send("press")
    }

    Row {
        visible: remote.running
        width: parent.width
        spacing: Theme.s2
        readonly property real third: (width - spacing * 2) / 3

        Btn {
            visible: remote.linked
            width: parent.third; center: true
            text: "Photo"
            checked: remote.mode === "photo"
            enabled: !remote.recording
            onClicked: remote.send("photo")
        }
        Btn {
            visible: remote.linked
            width: parent.third; center: true
            text: "Video"
            checked: remote.mode === "video"
            enabled: !remote.recording
            onClicked: remote.send("video")
        }
        Btn {
            width: remote.linked ? parent.third : parent.width
            center: true
            text: "Show window"
            onClicked: { remote.send("show"); closeSoon.restart(); }
        }
    }
    Timer { id: closeSoon; interval: 250; onTriggered: remote.done() }   // let the focus request leave first

    Text {
        visible: text !== ""
        width: parent.width
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        font.family: Theme.fontMono
        font.pixelSize: Theme.fsSmall - 1
        color: remote.outdated || (remote.running && !remote.linked) ? Theme.amber : Theme.muted
        text: remote.outdated ? "Update the camera app to control it from here. In the KURENAI folder: bash bin/kurenai-camera install"
            : !remote.running ? ""
            : !remote.linked ? "The camera is open but not answering yet. If this stays, close it and open it again."
            : remote.recording ? (remote.phase === "paused" ? "Paused " : "● Recording ") + remote.clock(remote.seconds)
            : "The camera is open."
    }
}
