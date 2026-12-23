import QtQuick
import Quickshell
import "."

// The menu behind the 紅 logo: the app's own settings, kept off the shooting screen. A FloatPanel that hangs under
// the logo, so it is as tall as its sections need and scrolls only when the window is too short.
// Every row here is something the app already does; nothing is a placeholder.
FloatPanel {
    id: menu
    property var app
    property bool open: false

    shown: open && !app.reviewing
    width: 280
    slideFrom: -12            // comes in from the left, where the logo is
    topClear: 68
    y: topClear               // hangs under the logo and grows downward

    readonly property real half: (width - pad * 2 - 6) / 2    // two buttons per row

    function openFolder(path, what) {
        if (!path) return app.say("The " + what + " folder is not known: start the camera with kurenai-camera");
        Quickshell.execDetached(["gio", "open", path]);
        open = false;
    }

    MenuHead { kanji: "撮"; title: "Shoot"; topGap: 0 }
    Grid {
        width: parent.width; columns: 2; spacing: 6
        Chip { width: menu.half; height: 36; label: menu.app.timerSeconds ? "Timer " + menu.app.timerSeconds + " s" : "Timer off"; onClicked: menu.app.cycleTimer() }
        Chip { width: menu.half; height: 36; label: menu.app.lowLight ? "Low light on" : "Low light off"; onClicked: menu.app.toggleLowLight() }
        Chip { width: menu.half; height: 36; label: menu.app.mirror ? "Mirror on" : "Mirror off"; onClicked: { menu.app.mirror = !menu.app.mirror; menu.app.save(); } }
        Chip { width: menu.half; height: 36; label: menu.app.micLabel; dim: !menu.app.micDevice; onClicked: menu.app.toggleMic() }
    }

    MenuHead { kanji: "設"; title: "Appearance" }
    Grid {
        width: parent.width; columns: 2; spacing: 6
        Chip { width: menu.half; height: 36; label: menu.app.grid ? "Grid thirds" : "Grid off"; onClicked: { menu.app.grid = !menu.app.grid; menu.app.save(); } }
        Chip { width: menu.half; height: 36; label: menu.app.histogram ? "Histogram on" : "Histogram off"; onClicked: { menu.app.histogram = !menu.app.histogram; menu.app.save(); } }
    }
    Txt { width: parent.width; text: "Grid and histogram show in Pro mode."; wrapMode: Text.WordWrap; font.pixelSize: Theme.fsSmall; color: CameraColors.muted }
    Chip {
        width: parent.width; height: 36
        label: CameraColors.follow ? "Wallpaper colours on" : "Wallpaper colours off"
        onClicked: { CameraColors.follow = !CameraColors.follow; menu.app.save(); }
    }

    MenuHead { kanji: "庫"; title: "Library" }
    Grid {
        width: parent.width; columns: 2; spacing: 6
        Chip { width: menu.half; height: 36; label: "Photos folder"; onClicked: menu.openFolder(Quickshell.env("KCAM_PHOTOS"), "photos") }
        Chip { width: menu.half; height: 36; label: "Videos folder"; onClicked: menu.openFolder(Quickshell.env("KCAM_VIDEOS"), "videos") }
    }

    MenuHead { kanji: "補"; title: "Camera" }
    Txt {
        width: parent.width; elide: Text.ElideMiddle
        text: menu.app.dev + "  ·  1280×720"
        font.family: Theme.fontMono; font.pixelSize: 12; color: CameraColors.muted
    }
    Chip {
        width: parent.width; height: 36; label: "Reset camera settings"; dim: !menu.app.ready
        onClicked: {
            if (!menu.app.ready) return menu.app.say("Camera controls are not read yet");
            menu.app.resetControls();
            menu.app.say("Camera settings reset");
        }
    }

    MenuHead { kanji: "鍵"; title: "Keys" }
    Column {
        width: parent.width; spacing: 6
        Repeater {
            model: [["Space, Enter", "Shoot or record"], ["P", "Pro mode"], ["Esc", "Close this menu, or cancel the timer"],
                    ["← → Del Ctrl+C", "In the photo viewer: browse, trash, copy"]]
            Row {
                required property var modelData
                width: parent.width; spacing: 8
                Txt { width: 112; text: parent.modelData[0]; font.family: Theme.fontMono; font.pixelSize: 12 }
                Txt { width: parent.width - 120; text: parent.modelData[1]; wrapMode: Text.WordWrap; font.pixelSize: 12; color: CameraColors.muted }
            }
        }
    }
}
