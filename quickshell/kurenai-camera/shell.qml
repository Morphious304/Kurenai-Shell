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
        minimumSize: Qt.size(720, 480)
        color: CameraColors.bg
        onVisibleChanged: {
            if (visible) return;
            // never leave a clip half-written: stop, finish it, then quit
            if (app.recording) { app.quitting = true; visible = true; recorder.stop(); }
            else if (flipper.running) { app.quitting = true; visible = true; }
            else Qt.quit();
        }

        // The shell's Camera panel drives the open app through this (`kurenai-camera control ...`).
        // The app stays the only thing that touches the camera; these do what its own buttons do.
        IpcHandler {
            target: "camera"
            function status(): string { return app.report(); }
            function press(): string { app.reviewing = false; app.press(); return app.report(); }     // Space
            function photo(): string { app.reviewing = false; app.setVideo(false); return app.report(); }
            function video(): string { app.reviewing = false; app.setVideo(true); return app.report(); }
        }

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
            property var savedPro: ({})    // Pro values from the last session
            property bool ready: false     // true once the camera's controls are read
            property bool video: false
            property bool useMic: true
            property bool quitting: false
            property bool tried: false     // the camera search has run, so "no camera" is now true
            property bool videoMirrored: true
            property string lastVideo: Quickshell.env("KCAM_LASTVIDEO") || ""
            readonly property bool recording: recorder.recorderState !== MediaRecorder.StoppedState
            readonly property var micDevice: {
                const list = devices.audioInputs;
                for (let i = 0; i < list.length; i++)
                    if (!list[i].description.startsWith("Monitor of")) return list[i];   // not desktop audio
                return null;
            }
            readonly property string micLabel: !micDevice ? "No microphone" : useMic ? "Mic on" : "Mic off"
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

            onReviewingChanged: if (reviewing) logoMenu.open = false
            function say(t) { note = t; noteTimer.restart(); }
            function fileUrl(p) { return p ? "file://" + encodeURI(p).replace(/#/g, "%23") : ""; }
            function save() {
                store.setText(JSON.stringify({ follow: CameraColors.follow, timer: timerSeconds, lowLight: lowLight, mirror: mirror, grid: grid, histogram: histogram,
                                               mic: useMic, proMode: proMode, pro: ready ? proValues : savedPro }));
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
                const mine = Object.assign({}, now);
                for (const n in savedPro)
                    if (found[n]) mine[n] = Math.max(found[n].min, Math.min(found[n].max, savedPro[n]));
                ctrls = found; base = now; proValues = mine; ready = true;
                sync();
            }
            function setControl(name, value) {
                proValues = Object.assign({}, proValues, { [name]: value });
                sync(); saveSoon.restart();
            }
            function resetControls() {
                const d = {};
                for (const n in ctrls) d[n] = ctrls[n].def;
                proValues = d;
                sync(); save();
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
            function toggleMode() { proMode = !proMode; sync(); save(); }
            function toggleMic() {
                if (recording) return say("Stop recording to change the microphone");
                if (!micDevice) return say("No microphone found: video records silently");
                useMic = !useMic; save();
            }
            function setVideo(on) {
                if (recording) return say("Stop recording first");
                countdown = 0; video = on;
            }
            function clock(ms) {
                const t = Math.floor(ms / 1000);
                return String(Math.floor(t / 60)).padStart(2, "0") + ":" + String(t % 60).padStart(2, "0");
            }
            function startRecording() {
                if (flipper.running) return say("Still mirroring the last clip");
                videoMirrored = mirror;
                const name = "KV_" + Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss") + ".mp4";
                recorder.outputLocation = fileUrl(Quickshell.env("KCAM_VIDEOS") + "/" + name);
                recorder.record();
            }
            function clipFinished() {
                const path = decodeURIComponent(recorder.actualLocation.toString().replace("file://", ""));
                if (!path) { if (quitting) Qt.quit(); return; }
                lastVideo = path;
                say("Finishing video, keep the app open");
                flipper.command = ["bash", Quickshell.env("KCAM_DIR") + "/kcam-save.sh", "video", path, videoMirrored ? "1" : "0"];
                flipper.running = true;
            }
            function openLibrary() {
                if (video) return lastVideo ? Quickshell.execDetached(["xdg-open", lastVideo]) : say("No videos yet");
                if (!shots.count) return say("No photos yet");
                countdown = 0; review.index = 0; reviewing = true;
            }
            function fire() { if (video) startRecording(); else shoot(); }
            function start() {
                tried = true;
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
            // one line for the shell's panel: "<state> <photo|video> <seconds>" (countdown or clip length)
            function report() {
                let state = "ready", n = 0;
                if (quitting) state = "busy";
                else if (!hasCamera) state = tried ? "nocamera" : "starting";
                else if (recording) {
                    state = recorder.recorderState === MediaRecorder.PausedState ? "paused" : "recording";
                    n = Math.floor(recorder.duration / 1000);
                } else if (countdown > 0) { state = "countdown"; n = countdown; }
                else if (video && flipper.running) state = "finishing";
                return state + " " + (video ? "video" : "photo") + " " + n;
            }
            function press() {
                if (!hasCamera) return say("No camera found");
                if (recording) return recorder.stop();
                if (countdown > 0) { countdown = 0; return say("Timer cancelled"); }
                if (timerSeconds > 0) countdown = timerSeconds; else fire();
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
                if (event.key === Qt.Key_Escape && logoMenu.open) { logoMenu.open = false; event.accepted = true; return; }   // the menu goes first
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
                    useMic = s.mic !== false;
                    proMode = s.proMode === true;
                    savedPro = s.pro || {};
                } catch (e) {}   // first launch: keep the defaults
                startDelay.start();
            }

            MediaDevices { id: devices }
            AudioInput { id: microphone }
            onMicDeviceChanged: if (micDevice) microphone.device = micDevice
            Timer {   // a recording whose clock never moves is not recording
                interval: 3000; running: app.recording && !app.quitting
                onTriggered: if (recorder.duration === 0) app.say("Recording is not producing video. See the terminal")
            }
            Timer { id: saveSoon; interval: 400; onTriggered: app.save() }
            Process {
                id: flipper
                onExited: code => {
                    app.say(code === 0 ? "Video saved" : "Video saved, but could not be finished");
                    if (app.quitting) Qt.quit();
                }
            }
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
                audioInput: app.useMic && app.micDevice ? microphone : null
                recorder: MediaRecorder {
                    id: recorder
                    mediaFormat { fileFormat: MediaFormat.MPEG4; videoCodec: MediaFormat.VideoCodec.H264; audioCodec: MediaFormat.AudioCodec.AAC }
                    quality: MediaRecorder.HighQuality
                    onRecorderStateChanged: if (recorderState === MediaRecorder.StoppedState) {
                        app.clipFinished();
                    }
                    onErrorOccurred: (error, message) => app.say("Recording: " + message)
                }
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
            Timer { interval: 1000; repeat: true; running: app.countdown > 0; onTriggered: if (--app.countdown === 0) app.fire() }
            Timer { id: noteTimer; interval: 2500; onTriggered: app.note = "" }

            Rectangle {
                id: stage
                visible: !app.reviewing   // the camera keeps running underneath
                anchors.fill: parent      // full-bleed: every control floats over the picture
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
                Chip {
                    anchors.horizontalCenter: parent.horizontalCenter; y: 12
                    visible: app.recording
                    label: (recorder.recorderState === MediaRecorder.PausedState ? "Paused " : "● Recording ") + app.clock(recorder.duration)
                           + (app.useMic && app.micDevice ? ", with sound" : ", no sound")
                }
                Histogram { x: 12; y: 68; source: out; visible: app.proMode && app.histogram && app.hasCamera && !app.reviewing }
                Txt {
                    anchors.centerIn: parent
                    visible: app.tried && !app.hasCamera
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

                // right rail: the quick toggles (Pro mode swaps it for the Pro panel)
                Rectangle {
                    id: rail
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    readonly property bool shown: !app.proMode && !app.recording
                    opacity: shown ? 1 : 0          // fades out as the Pro panel fades in
                    visible: opacity > 0
                    enabled: shown
                    Behavior on opacity { NumberAnimation { duration: Theme.durBase } }
                    width: 156; height: railCol.implicitHeight + 16
                    radius: Theme.rLg
                    color: CameraColors.floating
                    border { width: 1; color: CameraColors.border }
                    Column {
                        id: railCol
                        x: 8; y: 8; width: parent.width - 16; spacing: 6
                        Chip {
                            width: parent.width
                            label: app.timerSeconds ? "Timer " + app.timerSeconds + " s" : "Timer off"
                            onClicked: { app.cycleTimer(); }
                        }
                        Chip {
                            width: parent.width
                            label: app.lowLight ? "Low light on" : "Low light off"
                            onClicked: { app.toggleLowLight(); }
                        }
                        Chip {
                            width: parent.width
                            label: app.mirror ? "Mirror on" : "Mirror off"
                            onClicked: { app.mirror = !app.mirror; app.save(); }
                        }
                        Chip { width: parent.width; visible: app.video; label: app.micLabel; onClicked: app.toggleMic() }
                    }
                }

                // bottom dock: shutter in the middle, last shot / pause on its left, library / snapshot on its right
                Rectangle {   // dark disc behind the shutter ring
                    anchors.centerIn: shutter
                    width: 84; height: 84; radius: 42
                    color: CameraColors.floating
                }
                Rectangle {
                    id: shutter
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 16 }
                    width: 68; height: 68; radius: 34
                    color: app.video ? "transparent" : CameraColors.accent
                    border { width: 4; color: CameraColors.text }
                    scale: shot.pressed ? 0.92 : 1
                    Rectangle {   // record dot, or stop square while recording
                        anchors.centerIn: parent
                        visible: app.video
                        width: app.recording ? 26 : 50; height: width
                        radius: app.recording ? 6 : 25
                        color: CameraColors.accent
                    }
                    TapHandler { id: shot; onTapped: app.press() }
                }
                Rectangle {   // last shot (a play mark in video mode)
                    id: lastShot
                    anchors { right: shutter.left; rightMargin: 28; verticalCenter: shutter.verticalCenter }
                    visible: !app.recording
                    width: 52; height: 52; radius: Theme.rMd
                    color: CameraColors.panelBg
                    border { width: 1; color: CameraColors.text }
                    Image {
                        anchors { fill: parent; margins: 2 }
                        visible: !app.video
                        source: app.fileUrl(app.lastPhoto)
                        sourceSize.width: 104
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                    Txt { anchors.centerIn: parent; visible: app.video; text: "▶" }
                    TapHandler { onTapped: app.openLibrary() }
                }
                Chip {
                    id: pauseChip
                    anchors { right: shutter.left; rightMargin: 28; verticalCenter: shutter.verticalCenter }
                    visible: app.recording
                    label: recorder.recorderState === MediaRecorder.PausedState ? "Resume" : "Pause"
                    onClicked: recorder.recorderState === MediaRecorder.PausedState ? recorder.record() : recorder.pause()
                }
                Chip {
                    id: libraryChip
                    anchors { left: shutter.right; leftMargin: 28; verticalCenter: shutter.verticalCenter }
                    visible: !app.recording
                    label: app.video ? "Last video" : "Photos"
                    onClicked: app.openLibrary()
                }
                Chip {
                    id: snapshotChip
                    anchors { left: shutter.right; leftMargin: 28; verticalCenter: shutter.verticalCenter }
                    visible: app.recording
                    label: "Snapshot"
                    onClicked: app.shoot()
                }
            }

            // top strip, floating over the picture: logo, Photo / Video, status and Pro
            Item {
                id: strip
                visible: !app.reviewing
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 12 }
                height: 44
                Rectangle {   // the 紅 logo: opens the app menu
                    anchors.left: parent.left
                    width: 44; height: 44; radius: Theme.rMd
                    color: CameraColors.bg   // solid: the vermilion kanji needs a known background
                    border { width: 1; color: logoMenu.open ? CameraColors.accent : CameraColors.border }
                    Txt { anchors.centerIn: parent; text: "紅"; font.family: Theme.fontDisplay; color: CameraColors.accent; font.pixelSize: 20 }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: logoMenu.open = !logoMenu.open }
                }
                Rectangle {   // Photo / Video (hidden while recording: the recording chip takes this spot)
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !app.recording
                    width: modeRow.width + 8; height: 44; radius: Theme.rLg
                    color: CameraColors.floating
                    border { width: 1; color: CameraColors.border }
                    Row {
                        id: modeRow
                        x: 4; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                        Chip { height: 36; label: "Photo"; on: !app.video; onClicked: app.setVideo(false) }
                        Chip { height: 36; label: "Video"; on: app.video; onClicked: app.setVideo(true) }
                    }
                }
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    Rectangle {
                        width: statusText.implicitWidth + 24; height: 44; radius: Theme.rLg
                        color: CameraColors.floating
                        border { width: 1; color: CameraColors.border }
                        Txt {
                            id: statusText
                            anchors.centerIn: parent
                            text: app.hasCamera ? "1280×720, " + app.fps + " fps" : "No camera"
                            color: CameraColors.text; font.family: Theme.fontMono; font.pixelSize: 12
                        }
                    }
                    Chip { label: "Pro"; on: app.proMode; onClicked: app.toggleMode() }
                }
            }
            // the Pro panel: centred on the right edge, as tall as the open tab needs, scrolls only if it must.
            // Below the top strip always; above the bottom dock only where it would reach the dock's buttons.
            ProPanel {
                id: proPanel
                app: app
                shown: app.proMode && !app.reviewing
                anchors { right: parent.right; rightMargin: 12 }
                topClear: 68
                bottomClear: x < Math.max(libraryChip.x + libraryChip.width, snapshotChip.x + snapshotChip.width) + 12 ? 100 : 12
            }
            MouseArea {   // a click anywhere outside the open menu closes it (and does nothing else)
                anchors.fill: parent
                enabled: logoMenu.shown
                onPressed: logoMenu.open = false
            }
            // the logo menu hangs under the logo; it stays clear of the bottom dock when the window is narrow
            LogoMenu {
                id: logoMenu
                app: app
                anchors { left: parent.left; leftMargin: 12 }
                bottomClear: x + width > Math.min(lastShot.x, pauseChip.x) - 12 ? 100 : 12
            }
            Review {
                id: review
                anchors { fill: parent; margins: 8 }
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
