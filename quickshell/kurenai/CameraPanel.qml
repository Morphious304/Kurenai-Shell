import QtQuick

// Camera panel: opens the KURENAI Camera app. Opened from the Camera tile in quick settings or:
//   qs -c kurenai ipc call camera toggle
// It never touches the camera device itself: the app is its own Quickshell window (System.openCamera),
// and starting it a second time focuses the window that is already open.
// It sits where quick settings sits and is as tall as its content (the gallery section comes later).
PanelOverlay {
    id: root

    open: UiState.cameraPanelOpen
    place: "top-right"
    docked: Config.quickSettingsDocked && !Compositor.fullscreen
    layerName: "kurenai-camera-panel"
    onDismissed: UiState.cameraPanelOpen = false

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

                Btn {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    width: 32; height: 32; flat: true; center: true
                    icon: Theme.icons.close
                    onClicked: UiState.cameraPanelOpen = false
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
                width: parent.width
                wrapMode: Text.Wrap
                text: "Saved to the Kurenai Camera folders in Pictures and Videos."
                textFormat: Text.PlainText
                font.family: Theme.fontMono
                font.pixelSize: Theme.fsSmall - 1
                color: Theme.muted
            }
        }
    }
}
