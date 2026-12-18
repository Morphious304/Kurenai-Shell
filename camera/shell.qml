import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel
import "."

ShellRoot {
    FloatingWindow {
        title: "Kurenai Camera"
        implicitWidth: 960
        implicitHeight: 600
        color: CameraColors.bg
        onVisibleChanged: if (!visible) Qt.quit()

        Item {
            id: app
            anchors.fill: parent
            focus: true

            property int timerSeconds: 0
            property bool lowLight: false
            property bool proMode: false
            property bool grid: true
            property bool histogram: true
            property var ctrls: ({})       // what the camera has: ranges and defaults
            property var base: ({})        // its settings before the app opened (used by Minimal)
            property var proValues: ({})
            property var sent: ({})
            readonly property var values: proMode ? proValues : base
            property bool mirror: true
            property bool saving: false
            property bool reviewing: false
            property bool shotMirrored: true
            property int countdown: 0
            property int frames: 0
            property int fps: 0
            property bool hasCamera: false
            property string note: ""
            property string lastPhoto: ""
            readonly property string dev: Quickshell.env("KCAM_DEV") || "/dev/video0"

            function say(t) { note = t; noteTimer.restart(); }
            function fileUrl(p) { return p ? "file://" + encodeURI(p).replace(/#/g, "%23") : ""; }
            function save() {
                store.setText(JSON.stringify({ follow: CameraColors.follow, timer: timerSeconds, lowLight: lowLight, mirror: mirror, grid: grid, histogram: histogram }));
            }
            function loadControls(listing) {
                const found = {}, now = {};
                for (const line of listing.split("\n")) {
                    const m = line.match(/^\s*(\w+)\s+0x[0-9a-f]+\s+\((int|bool|menu)\)\s*:(.*)$/);
                    if (!m) continue;
                    const p = {};
                    const pairs = /(\w+)=(-?\d+)/g;
                    for (let pair; (pair = pairs.exec(m[3]));) p[pair[1]] = Number(pair[2]);
                    found[m[1]] = { min: p.min ?? 0, max: p.max ?? 1, step: p.step || 1, def: p.default ?? 0 };
                    now[m[1]] = p.value ?? 0;
                }
                for (const line of saved.text().split("\n")) {      // the launcher's copy of the originals
                    const kv = line.split("=");
                    if (kv.length === 2) now[kv[0]] = Number(kv[1]);
                }
                ctrls = found; base = now; proValues = Object.assign({}, now);
                sync();
            }
            function setControl(name, value) {
                proValues = Object.assign({}, proValues, { [name]: value });
                sync();
            }
            function resetControls() {
                const d = {};
                for (const n in ctrls) d[n] = ctrls[n].def;
                proValues = d;
                sync();
            }
            function sync() { flush.start(); }     // groups quick slider movements into one write
            function write() {
                if (writer.running) return flush.start();
                const want = Object.assign({}, values);
                if (ctrls.exposure_dynamic_framerate) want.exposure_dynamic_framerate = lowLight ? 1 : 0;
                const changed = n => want[n] !== sent[n];
                const out = [];
                for (const n in ctrls) {
                    if (n === "exposure_time_absolute") {
                        if (want.auto_exposure === 1 && (changed(n) || changed("auto_exposure"))) out.push(n + "=" + want[n]);
                    } else if (n === "white_balance_temperature") {
                        if (want.white_balance_automatic === 0 && (changed(n) || changed("white_balance_automatic"))) out.push(n + "=" + want[n]);
                    } else if (changed(n)) out.push(n + "=" + want[n]);
                }
                sent = want;
                if (!out.length) return;
                writer.command = ["bash", Quickshell.env("KCAM_DIR") + "/kcam-ctl.sh", "set", dev].concat(out);
                writer.running = true;
            }
            function toggleLowLight() { lowLight = !lowLight; sync(); save(); }
            function cycleTimer() { timerSeconds = timerSeconds === 0 ? 3 : timerSeconds === 3 ? 10 : 0; save(); }
            function toggleMode() { proMode = !proMode; sync(); }
            function start() {
                const list = devices.videoInputs;
                for (let i = 0; i < list.length; i++)
                    for (const f of list[i].videoFormats)
                        if (f.resolution.width === 1280 && f.resolution.height === 720 && f.maxFrameRate >= 29) {
                            camera.cameraDevice = list[i];
                            camera.cameraFormat = f;
                            camera.start();
                            hasCamera = true;
                            settle.start();
                            return;
                        }
            }
            function press() {
                if (!hasCamera) return say("No camera to take a photo with");
                if (countdown > 0) { countdown = 0; return say("Timer cancelled"); }
                if (timerSeconds > 0) countdown = timerSeconds; else shoot();
            }
            function shoot() {
                if (saving || !capture.readyForCapture) return say("Camera is not ready yet");
                const name = "KC_" + Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss-zzz") + ".jpg";
                shotMirrored = mirror;   // as it was when the shutter fired
                saving = true;
                capture.captureToFile(Quickshell.env("KCAM_STAGE") + "/" + name);
                flash.restart();
            }

            Keys.onPressed: event => {
                if (event.isAutoRepeat) return;
                if (app.reviewing) {
                    if (event.key === Qt.Key_Left) review.step(-1);
                    else if (event.key === Qt.Key_Right) review.step(1);
                    else if (event.key === Qt.Key_Delete) review.trash();
                    else if (event.matches(StandardKey.Copy)) review.copy();
                    else if (event.key === Qt.Key_Escape || event.key === Qt.Key_Space) app.reviewing = false;
                    else return;
                    event.accepted = true;
                    return;
                }
                if (event.key === Qt.Key_Space || event.key === Qt.Key_Return) { press(); event.accepted = true; }
                else if (event.key === Qt.Key_P) toggleMode();
                else if (event.key === Qt.Key_Escape && countdown > 0) { countdown = 0; say("Timer cancelled"); }
            }

            FileView { id: store; path: Quickshell.env("KCAM_CONFIG") + "/settings.json"; blockLoading: true; printErrors: false }
            Component.onCompleted: {
                try {
                    const s = JSON.parse(store.text());
                    CameraColors.follow = s.follow !== false;
                    timerSeconds = s.timer || 0;
                    lowLight = s.lowLight === true;
                    mirror = s.mirror !== false;
                    grid = s.grid !== false;
                    histogram = s.histogram !== false;
                } catch (e) {}   // first launch: keep the defaults
                startDelay.start();
            }

            MediaDevices { id: devices }
            Process {
                id: saver
                onExited: code => {
                    app.saving = false;
                    app.say(code === 0 ? "Photo saved" : code === 3 ? "Saved, but could not mirror it" : "Photo could not be saved");
                }
            }
            FolderListModel {
                id: shots
                folder: app.fileUrl(Quickshell.env("KCAM_PHOTOS"))
                nameFilters: ["*.jpg"]
                showDirs: false
                sortField: FolderListModel.Name
                sortReversed: true          // names are timestamps, so newest comes first
                onCountChanged: {
                    app.lastPhoto = count ? get(0, "filePath") : "";
                    if (count === 0) app.reviewing = false;
                    else if (review.index >= count) review.index = count - 1;
                }
            }
            CaptureSession {
                camera: Camera { id: camera; onErrorOccurred: (error, message) => app.say("Camera: " + message) }
                imageCapture: ImageCapture {
                    id: capture
                    onImageSaved: (id, path) => {
                        saver.command = ["bash", Quickshell.env("KCAM_DIR") + "/kcam-save.sh", app.shotMirrored ? "flip" : "move",
                                         path, Quickshell.env("KCAM_PHOTOS") + "/" + path.split("/").pop()];
                        saver.running = true;
                    }
                    onErrorOccurred: (id, error, message) => { app.saving = false; app.say("Not saved: " + message); }
                }
                videoOutput: out
            }
            Connections { target: out.videoSink; function onVideoFrameChanged() { app.frames++; } }
            Timer { id: startDelay; interval: 500; onTriggered: app.start() }
            Timer { id: settle; interval: 1000; onTriggered: lister.running = true }
            Timer { id: flush; interval: 60; onTriggered: app.write() }
            FileView { id: saved; path: Quickshell.env("KCAM_STATE"); blockLoading: true; printErrors: false }
            Process {
                id: lister
                command: ["v4l2-ctl", "-d", app.dev, "--list-ctrls"]
                stdout: StdioCollector { onStreamFinished: app.loadControls(text) }
            }
            Process { id: writer; onExited: code => { if (code !== 0) app.say("The camera refused a setting"); } }
            Timer { interval: 2000; running: true; repeat: true; onTriggered: { app.fps = Math.round(app.frames / 2); app.frames = 0; } }
            Timer { interval: 1000; repeat: true; running: app.countdown > 0; onTriggered: if (--app.countdown === 0) app.shoot() }
            Timer { id: noteTimer; interval: 2500; onTriggered: app.note = "" }

            Item {
                id: bar
                width: parent.width
                height: Theme.barHeight
                Row {
                    x: 14; spacing: 8; anchors.verticalCenter: parent.verticalCenter
                    Txt { text: "紅"; font.family: Theme.fontDisplay; color: CameraColors.accent; font.pixelSize: 15 }
                    Txt { text: "Camera"; font.weight: Font.DemiBold }
                }
                Txt {
                    anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    text: app.hasCamera ? "1280×720, " + app.fps + " fps" : "No camera"
                    color: CameraColors.muted; font.family: Theme.fontMono; font.pixelSize: 12
                }
            }
            Rectangle {
                id: stage
                visible: !app.reviewing   // the camera keeps running underneath
                anchors { top: bar.bottom; left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8; topMargin: 0
                          rightMargin: app.proMode ? 316 : 8 }
                radius: Theme.rLg
                color: CameraColors.surface

                VideoOutput {
                    id: out
                    anchors.fill: parent
                    // Mirror flips the preview here and the saved photo in kcam-save.sh
                    transform: Scale { origin.x: out.width / 2; xScale: app.mirror ? -1 : 1 }
                }
                Item {   // rule of thirds, over the picture only
                    x: out.contentRect.x; y: out.contentRect.y; width: out.contentRect.width; height: out.contentRect.height
                    visible: app.proMode && app.grid && app.hasCamera
                    Repeater {
                        model: 2
                        Rectangle { required property int index; x: parent.width * (index + 1) / 3; width: 1; height: parent.height; color: "#60F4E8BE" }
                    }
                    Repeater {
                        model: 2
                        Rectangle { required property int index; y: parent.height * (index + 1) / 3; height: 1; width: parent.width; color: "#60F4E8BE" }
                    }
                }
                Histogram { x: 12; y: 12; source: out; visible: app.proMode && app.histogram && app.hasCamera && !app.reviewing }
                Txt {
                    anchors.centerIn: parent
                    visible: !app.hasCamera
                    text: "No 720p camera found. Close other camera apps, then reopen."
                }
                Txt {
                    anchors.centerIn: parent
                    visible: app.countdown > 0
                    text: app.countdown
                    font.pixelSize: 120; font.weight: Font.Bold
                    style: Text.Outline; styleColor: "#80000000"
                }
                Rectangle {
                    id: white
                    anchors.fill: parent
                    color: "white"; opacity: 0
                    NumberAnimation on opacity { id: flash; running: false; from: 0.8; to: 0; duration: Theme.durBase }
                }
                Flow {
                    x: 12; y: 12; spacing: 8
                    width: parent.width - 190
                    visible: !app.proMode
                    Chip {
                        label: app.timerSeconds ? "Timer " + app.timerSeconds + " s" : "Timer off"
                        onClicked: { app.cycleTimer(); }
                    }
                    Chip {
                        label: app.lowLight ? "Low light on" : "Low light off"
                        onClicked: { app.toggleLowLight(); }
                    }
                    Chip {
                        label: app.mirror ? "Mirror on" : "Mirror off"
                        onClicked: { app.mirror = !app.mirror; app.save(); }
                    }
                    Chip {
                        label: CameraColors.follow ? "Wallpaper colours on" : "Wallpaper colours off"
                        onClicked: { CameraColors.follow = !CameraColors.follow; app.save(); }
                    }
                }
                Row {
                    parent: app.proMode ? proPanel.segSlot : stage
                    x: app.proMode ? 0 : parent.width - width - 12
                    y: app.proMode ? 0 : 12
                    spacing: 4
                    Chip { label: "Minimal"; on: !app.proMode; onClicked: if (app.proMode) app.toggleMode() }
                    Chip { label: "Pro"; on: app.proMode; onClicked: if (!app.proMode) app.toggleMode() }
                }
                Row {
                    parent: app.proMode ? proPanel.dockSlot : stage
                    x: (parent.width - width) / 2
                    y: parent.height - height - (app.proMode ? 0 : 16)
                    spacing: app.proMode ? 8 : 32
                    Rectangle {
                        width: app.proMode ? 52 : 116; height: 68; color: "transparent"
                        Rectangle {
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            width: 52; height: 52; radius: Theme.rMd
                            color: CameraColors.panelBg
                            border { width: 1; color: CameraColors.text }
                            Image {
                                anchors { fill: parent; margins: 2 }
                                source: app.fileUrl(app.lastPhoto)
                                sourceSize.width: 104
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                            TapHandler { onTapped: {
                                if (!shots.count) return app.say("No photos yet");
                                app.countdown = 0; review.index = 0; app.reviewing = true;
                            } }
                        }
                    }
                    Rectangle {
                        width: 68; height: 68; radius: 34
                        color: CameraColors.accent
                        border { width: 4; color: CameraColors.text }
                        scale: shot.pressed ? 0.92 : 1
                        TapHandler { id: shot; onTapped: app.press() }
                    }
                    Row {
                        spacing: 4; anchors.verticalCenter: parent.verticalCenter
                        Chip { label: "Photo"; on: true }
                        Chip { label: "Video"; dim: true; onClicked: app.say("Video arrives in stage 4") }
                    }
                }
            }
            ProPanel {
                id: proPanel
                app: app
                width: 300
                anchors { top: bar.bottom; bottom: parent.bottom; right: parent.right; rightMargin: 8; bottomMargin: 8 }
                visible: app.proMode && !app.reviewing
            }
            Review {
                id: review
                anchors { fill: parent; margins: 8; topMargin: bar.height }
                visible: app.reviewing
                photos: shots
                onBack: app.reviewing = false
                onSay: text => app.say(text)
            }
            Chip {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 118 }
                visible: app.note !== ""
                label: app.note
            }
        }
    }
}
