import QtQuick
import Quickshell
import Quickshell.Io
import "."

Item {
    id: review
    property var photos
    property int index: 0
    readonly property string path: photos && index < photos.count ? photos.get(index, "filePath") : ""
    property string okText
    property string failText
    signal back
    signal say(string text)

    function url(p) { return p ? "file://" + encodeURI(p).replace(/#/g, "%23") : ""; }
    function step(by) { index = Math.max(0, Math.min(photos.count - 1, index + by)); }
    function run(command, ok, fail) {
        if (job.running || !path) return;
        okText = ok; failText = fail; job.command = command; job.running = true;
    }
    function trash() { run(["gio", "trash", "--", path], "Moved to trash", "Could not move it to trash"); }
    function copy() {
        if (!path) return;
        if (!Quickshell.env("KCAM_COPY")) return say("Install wl-clipboard to copy photos");
        Quickshell.execDetached(["sh", "-c", "wl-copy --type image/jpeg < \"$1\"", "sh", path]);
        say("Copied");
    }
    function mirrored() {
        run(["bash", Quickshell.env("KCAM_DIR") + "/kcam-save.sh", "copy", path, path.replace(/\.jpg$/, "_mirrored.jpg")],
            "Mirrored copy saved", "No copy made: it may already exist");
    }

    Process { id: job; onExited: code => review.say(code === 0 ? review.okText : review.failText) }

    Rectangle {
        anchors { top: parent.top; left: parent.left; right: parent.right; bottom: strip.top; bottomMargin: 8 }
        radius: Theme.rLg
        color: CameraColors.surface
        Image {
            anchors { fill: parent; margins: 8 }
            source: review.url(review.path)
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            cache: false
            TapHandler { onTapped: Quickshell.execDetached(["xdg-open", review.path]) }
        }
        Chip { x: 12; y: 12; label: review.path.split("/").pop() }
    }
    ListView {
        id: strip
        anchors { bottom: actions.top; bottomMargin: 8; horizontalCenter: parent.horizontalCenter }
        width: Math.min(parent.width, contentWidth)
        height: 48
        orientation: ListView.Horizontal
        spacing: 8
        clip: true
        model: review.photos
        currentIndex: review.index
        delegate: Rectangle {
            id: thumb
            required property string filePath
            required property int index
            width: 76; height: 48; radius: Theme.rSm
            color: CameraColors.surface
            border.width: index === review.index ? 2 : 0
            border.color: CameraColors.accent
            Image { anchors { fill: parent; margins: 2 } source: review.url(thumb.filePath); sourceSize.width: 144
                    fillMode: Image.PreserveAspectCrop; asynchronous: true }
            TapHandler { onTapped: review.index = thumb.index }
        }
    }
    Row {
        id: actions
        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
        spacing: 6
        Chip { label: "Back to camera"; on: true; onClicked: review.back() }
        Chip { label: "Open folder"; onClicked: Quickshell.execDetached(["xdg-open", Quickshell.env("KCAM_PHOTOS")]) }
        Chip { label: "Copy"; onClicked: review.copy() }
        Chip { label: "Save mirrored copy"; onClicked: review.mirrored() }
        Chip { label: "Delete"; onClicked: review.trash() }
    }
}
