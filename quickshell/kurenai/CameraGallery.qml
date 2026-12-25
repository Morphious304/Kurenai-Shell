import QtQuick
import QtQml.Models
import Quickshell.Io
import Qt.labs.folderlistmodel

// The mini gallery in the Camera panel: what the camera saved, newest first.
// Tap selects, Ctrl+tap adds, double-tap opens, dragging a tile carries the file (or the selection) to another
// window as a copy. Actions: Copy, Copy path, Show in yazi, Delete (to the trash).
// There is no Cut button on purpose: the clipboard list says which files, not "move them", and yazi
// copies when pasting from the clipboard. Move files inside yazi (Show in yazi, then x and p).
// Every file action goes through `kurenai-camera gallery ...`, which only touches files inside the camera folders.
// Nothing here exists while the gallery is closed (the panel loads it on demand).
Column {
    id: gallery

    property real gridHeight: 216
    signal done()                       // something opened in another window: the panel should get out of the way

    property string tab: "photos"       // "photos" | "videos"
    property string photosDir: ""       // stays "" until the folder exists: FolderListModel would list the
    property string videosDir: ""       // shell's working directory if it were given an empty folder
    readonly property string dir: tab === "photos" ? photosDir : videosDir
    property var selected: ({})         // filePath -> true (reassigned on every change so bindings run again)
    readonly property var selectedPaths: Object.keys(selected)
    property string note: ""
    property bool warn: false
    property bool dragging: false       // a file is on its way to another window (the panel lets the pointer through)

    readonly property var files: models.count > 0 ? models.object : null
    readonly property int total: files ? files.count : 0

    spacing: Theme.s2

    // the launcher is found like System.openCamera does; an old launcher would treat "gallery" as "open the camera",
    // so it is checked for the subcommand first
    readonly property string launcher: 'k=$(command -v kurenai-camera || echo "$HOME/.local/bin/kurenai-camera"); '
        + '[ -x "$k" ] || { echo result=notinstalled; exit 0; }; '
        + 'grep -q "^  gallery)" "$k" || { echo result=old; exit 0; }; exec "$k" gallery "$@"'

    function fileUrl(p) { return p ? "file://" + encodeURI(p).replace(/#/g, "%23").replace(/\?/g, "%3F") : ""; }

    // what a drag carries: the whole selection if the dragged file is part of it, otherwise just that file
    function uriList(path) {
        const paths = selected[path] === true ? selectedPaths : [path];
        return paths.map(p => "file://" + p.split("/").map(encodeURIComponent).join("/")).join("\r\n") + "\r\n";
    }

    function when(name) {               // KV_2026-12-24_14-03-11.mp4 -> "24 Dec 14:03"
        const m = name.match(/_(\d{4})-(\d\d)-(\d\d)_(\d\d)-(\d\d)/);
        const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
        return m ? Number(m[3]) + " " + months[Number(m[2]) - 1] + " " + m[4] + ":" + m[5] : name;
    }

    function say(text, isWarning) { note = text; warn = isWarning === true; }

    function run(verb, args) {
        if (job.running) return;
        job.verb = verb;
        job.amount = verb === "reveal" ? args.length - 1 : args.length;
        job.command = ["sh", "-c", launcher, "sh", verb].concat(args);
        job.running = true;
    }

    function select(path, add) {
        const next = add ? Object.assign({}, selected) : {};
        if (add && next[path]) delete next[path];
        else next[path] = true;
        selected = next;
        say("", false);
    }

    function prune() {                  // forget selected files that are gone
        const next = {};
        for (let i = 0; i < total; i++) {
            const p = files.get(i, "filePath");
            if (selected[p]) next[p] = true;
        }
        selected = next;
    }

    function handle(verb, amount, output) {
        const r = {};
        for (const line of output.split("\n")) {
            const i = line.indexOf("=");
            if (i > 0) r[line.slice(0, i)] = line.slice(i + 1);
        }
        const noYazi = "The copy/cut functions are built around the yazi file manager. "
                     + "Please install yazi if you want to use them.";
        const many = amount === 1 ? "1 file" : amount + " files";

        if (r.result === "notinstalled") return say("The camera app is not installed. In the KURENAI folder: bash bin/kurenai-camera install", true);
        if (r.result === "old") return say("Update the camera app. In the KURENAI folder: bash bin/kurenai-camera install", true);
        if (r.result === "nowlcopy") return say("Copy needs wl-clipboard: sudo pacman -S wl-clipboard", true);
        if (r.result === "noyazi") return say(noYazi + "\nsudo pacman -S yazi", true);
        if (r.result === "noterm") return say("Could not find your terminal (" + Config.terminal + "). Set it with: kurenai-conf set terminal NAME", true);
        if (r.result === "badfile") return say("That file is no longer in the camera folders.", true);
        if (r.result !== "ok") return say("That did not work.", true);

        if (verb === "paths") {
            photosDir = r.photos || "";
            videosDir = r.videos || "";
        } else if (verb === "copy") {
            if (r.yazi !== "1") say(noYazi + "\nsudo pacman -S yazi (other apps can still paste the copy)", true);
            else if (r.native === "1") say("Copied " + many + ". In yazi (in kitty), press Ctrl+Shift+V to paste.", false);
            else say("Copied " + many + ". To paste into yazi it needs to be 26.8.15 or newer, inside kitty 0.44.1 or newer.", true);
        } else if (verb === "copy-path") {
            say(amount === 1 ? "Path copied." : amount + " paths copied.", false);
        } else if (verb === "trash") {
            selected = ({});
            say("Moved " + many + " to the trash.", false);
        } else if (verb === "open" || verb === "reveal") {
            gallery.done();
        }
    }

    onTabChanged: { selected = ({}); say("", false); }
    Component.onCompleted: run("paths", [])

    Process {
        id: job
        property string verb: ""
        property int amount: 0
        stdout: StdioCollector { onStreamFinished: gallery.handle(job.verb, job.amount, text) }
    }

    Instantiator {
        id: models
        active: gallery.dir !== ""
        delegate: FolderListModel {
            folder: gallery.fileUrl(gallery.dir)
            nameFilters: gallery.tab === "photos" ? ["*.jpg"] : ["*.mp4"]
            showDirs: false
            sortField: FolderListModel.Name
            sortReversed: true          // names are timestamps, so newest comes first
            onCountChanged: Qt.callLater(gallery.prune)
        }
    }

    // ---- tabs ------------------------------------------------------------------------------------------
    Row {
        width: parent.width
        spacing: Theme.s2
        Btn {
            width: (parent.width - Theme.s2) / 2
            center: true
            checked: gallery.tab === "photos"
            text: "Photos"
            onClicked: gallery.tab = "photos"
        }
        Btn {
            width: (parent.width - Theme.s2) / 2
            center: true
            checked: gallery.tab === "videos"
            text: "Videos"
            onClicked: gallery.tab = "videos"
        }
    }

    // ---- grid ------------------------------------------------------------------------------------------
    Item {
        width: parent.width
        height: gallery.gridHeight

        Text {
            anchors.centerIn: parent
            visible: gallery.total === 0
            text: gallery.tab === "photos" ? "No photos yet" : "No videos yet"
            font.family: Theme.fontUi
            font.pixelSize: Theme.fsBase
            color: Theme.muted
        }

        GridView {
            id: grid
            anchors.fill: parent
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            cellWidth: Math.floor(width / 4)
            cellHeight: 72
            model: gallery.files

            delegate: Item {
                id: cell
                required property string fileName
                required property string filePath
                readonly property bool picked: gallery.selected[filePath] === true
                width: grid.cellWidth
                height: grid.cellHeight

                Drag.dragType: Drag.Automatic
                Drag.supportedActions: Qt.CopyAction            // never move the camera's own files
                Drag.mimeData: ({ "text/uri-list": gallery.uriList(cell.filePath) })
                Drag.imageSource: gallery.tab === "photos" ? gallery.fileUrl(cell.filePath) : ""
                Drag.imageSourceSize: Qt.size(96, 72)
                Drag.active: drag.active
                Drag.onDragStarted: gallery.dragging = true
                // the result is not looked at: Qt reported "not accepted" for drops that did arrive
                Drag.onDragFinished: gallery.dragging = false
                Component.onDestruction: if (drag.active) gallery.dragging = false
                DragHandler { id: drag; target: null }

                Rectangle {
                    anchors { fill: parent; margins: 3 }
                    radius: Theme.rSm
                    color: Theme.surface

                    Image {
                        anchors { fill: parent; margins: 2 }
                        visible: gallery.tab === "photos"
                        source: visible ? gallery.fileUrl(cell.filePath) : ""
                        sourceSize: Qt.size(176, 144)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                    Column {
                        anchors.centerIn: parent
                        visible: gallery.tab === "videos"
                        spacing: Theme.s1
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Theme.icons.play
                            font.family: Theme.fontIcon
                            font.pixelSize: Theme.fsIcon
                            color: Theme.text
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: gallery.when(cell.fileName)
                            textFormat: Text.PlainText
                            font.family: Theme.fontMono
                            font.pixelSize: 9
                            color: Theme.muted
                        }
                    }
                    Rectangle {                          // hover and selection frame, above the picture
                        anchors.fill: parent
                        radius: parent.radius
                        color: "transparent"
                        border.width: cell.picked ? 2 : 1
                        border.color: cell.picked ? Theme.accent : tap.containsMouse ? Theme.borderStrong : Theme.border
                    }
                    Rectangle {                          // a tick, so selection does not rely on colour alone
                        visible: cell.picked
                        anchors { top: parent.top; right: parent.right; margins: 4 }
                        width: 16
                        height: 16
                        radius: 8
                        color: Theme.accent
                        Text {
                            anchors.centerIn: parent
                            text: Theme.icons.check
                            font.family: Theme.fontIcon
                            font.pixelSize: 9
                            color: Theme.inkOnAccent
                        }
                    }
                    MouseArea {
                        id: tap
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: m => gallery.select(cell.filePath, (m.modifiers & Qt.ControlModifier) !== 0)
                        onDoubleClicked: gallery.run("open", [cell.filePath])
                    }
                }
            }

            Rectangle {                                  // thin scroll mark, only when there is more below or above
                parent: grid
                visible: grid.visibleArea.heightRatio < 1
                anchors.right: parent.right
                y: grid.visibleArea.yPosition * grid.height
                width: 3
                height: grid.visibleArea.heightRatio * grid.height
                radius: 1.5
                color: Theme.borderStrong
            }
        }
    }

    // ---- actions on the selection ----------------------------------------------------------------------
    Grid {
        width: parent.width
        columns: 2
        spacing: Theme.s2
        readonly property real half: (width - Theme.s2) / 2
        Btn {
            width: parent.half
            center: true
            enabled: gallery.selectedPaths.length > 0
            icon: Theme.icons.clipboard
            text: "Copy"
            onClicked: gallery.run("copy", gallery.selectedPaths)
        }
        Btn {
            width: parent.half
            center: true
            enabled: gallery.selectedPaths.length > 0
            icon: Theme.icons.file
            text: "Copy path"
            onClicked: gallery.run("copy-path", gallery.selectedPaths)
        }
        Btn {
            width: parent.half
            center: true
            enabled: gallery.selectedPaths.length === 1     // yazi opens one place
            icon: Theme.icons.folder
            text: "Show in yazi"
            onClicked: gallery.run("reveal", [Config.terminal].concat(gallery.selectedPaths))
        }
        Btn {
            width: parent.half
            center: true
            enabled: gallery.selectedPaths.length > 0
            icon: Theme.icons.trash
            text: "Delete"
            onClicked: gallery.run("trash", gallery.selectedPaths)
        }
    }

    // ---- what happened, or how to use it ----------------------------------------------------------------
    Row {
        width: parent.width
        spacing: Theme.s2
        Rectangle {                                      // amber bar marks a warning; the text keeps its own colour
            visible: gallery.warn
            width: 3
            height: noteText.height
            radius: 1.5
            color: Theme.amber
        }
        Text {
            id: noteText
            width: parent.width - (gallery.warn ? 3 + Theme.s2 : 0)
            wrapMode: Text.Wrap
            text: gallery.note !== "" ? gallery.note
                : gallery.selectedPaths.length > 1 ? gallery.selectedPaths.length + " selected. Delete moves to the trash."
                : "Tap to select, Ctrl+tap for more, double-tap to open, or drag out to copy."
            textFormat: Text.PlainText
            font.family: Theme.fontUi
            font.pixelSize: Theme.fsSmall
            color: gallery.warn ? Theme.text : Theme.muted
        }
    }
}
