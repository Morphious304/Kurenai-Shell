import QtQuick

// Camera panel: opens the KURENAI Camera app and shows what it saved (the folder button: CameraGallery.qml).
// Opened from the Camera tile in quick settings or:
//   qs -c kurenai ipc call camera toggle
// It never touches the camera device itself: the app is its own Quickshell window (System.openCamera),
// and starting it a second time focuses the window that is already open.
// It sits where quick settings sits and is as tall as its content.
PanelOverlay {
    id: root

    open: UiState.cameraPanelOpen
    place: "top-right"
    docked: Config.quickSettingsDocked && !Compositor.fullscreen
    layerName: "kurenai-camera-panel"
    onDismissed: UiState.cameraPanelOpen = false
    passThrough: galleryLoader.item ? galleryLoader.item.dragging : false     // drag-out from the gallery

    property string view: "camera"          // "camera" | "gallery"
    onOpenChanged: if (open) view = "camera"
    readonly property real maxBodyH: (root.screen ? root.screen.height : 900) - Theme.barHeight - Theme.popupMargin * 2

    PanelFrame {
        docked: root.docked
        bodyWidth: Theme.qsWidth
        bodyHeight: col.implicitHeight + Theme.s3 * 2

        Column {
            id: col
            x: Theme.s3
            y: Theme.s3
            width: parent.width - Theme.s3 * 2
            spacing: Theme.s3

            // ---- header: seal, title, close -----------------------------------------------------
            Item {
                width: parent.width
                height: 32

                Row {
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    spacing: Theme.s2
                    Rectangle {                      // the hanko seal, same as the launcher's
                        anchors.verticalCenter: parent.verticalCenter
                        width: 24
                        height: 24
                        radius: Theme.rSm
                        color: Theme.accent
                        Text {
                            anchors.centerIn: parent
                            text: "\u7D05"
                            font.family: Theme.fontDisplay
                            font.pixelSize: 14
                            font.weight: Font.Bold
                            color: Theme.inkOnAccent
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Camera"
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.fsBase + 1
                        font.weight: Font.DemiBold
                        color: Theme.text
                    }
                }

                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: Theme.s1
                    Btn {                            // gallery on / off
                        width: 32; height: 32; flat: true; center: true
                        checked: root.view === "gallery"
                        icon: Theme.icons.folder
                        onClicked: root.view = root.view === "gallery" ? "camera" : "gallery"
                    }
                    Btn {
                        width: 32; height: 32; flat: true; center: true
                        icon: Theme.icons.close
                        onClicked: UiState.cameraPanelOpen = false
                    }
                }
            }

            // ---- open the app (a filled button: this is the one thing the panel is for) ------------
            Btn {
                width: parent.width
                height: 44
                center: true
                checked: true
                icon: Theme.icons.camera
                text: "Open camera"
                onClicked: { System.openCamera(); UiState.cameraPanelOpen = false; }
            }

            Text {
                visible: root.view === "camera"
                width: parent.width
                wrapMode: Text.Wrap
                text: "Saved to the Kurenai Camera folders in Pictures and Videos."
                textFormat: Text.PlainText
                font.family: Theme.fontMono
                font.pixelSize: Theme.fsSmall - 1
                color: Theme.muted
            }

            // ---- the gallery: only exists while it is shown ------------------------------------------
            Loader {
                id: galleryLoader
                width: parent.width
                active: root.visible && root.view === "gallery"
                visible: active
                sourceComponent: CameraGallery {
                    // header, open button, tabs, actions and note take about 280 px
                    gridHeight: Math.max(72, Math.min(216, root.maxBodyH - 280))
                    onDone: UiState.cameraPanelOpen = false
                }
            }
        }
    }
}
