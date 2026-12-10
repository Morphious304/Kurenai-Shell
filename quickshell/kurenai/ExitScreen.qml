import QtQuick
import Quickshell
import Quickshell.Wayland

// The exit screen: what you see while log out, restart and shut down wait for your apps (state: ExitState.qml, work: kurenai-exit).
//
//   Ink wash   a calm full screen over everything: the vermilion seal, one line saying what is closing, a hairline progress
//              bar and a chip per app that is struck through as it closes. Cancel is a quiet button, Esc does the same.
//              Force quit appears only after a few seconds, and asks twice.
//   Small card When an app does not close (usually it is asking "save changes?"), the wash steps aside and this card takes
//              its place at the bottom of the screen, and ONLY the card takes clicks: you can reach the app's own window.
//              Answer it and the wash comes back by itself.
//
// One window per screen, all showing the same state. Colours and sizes are the shell's (Theme), so it follows wallpaper colours,
// and "Reduce motion" turns every fade and the seal's breathing off.
Variants {
    model: Quickshell.screens

    PanelWindow {
        id: win

        required property var modelData
        screen: modelData

        visible: ExitState.shown || wash.opacity > 0.01 || card.opacity > 0.01
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"

        WlrLayershell.namespace: "kurenai-exit"
        WlrLayershell.layer: WlrLayer.Overlay
        // wash: the screen owns the keyboard (Esc cancels). card: it does not, the app you have to answer needs it.
        WlrLayershell.keyboardFocus: ExitState.shown && !ExitState.compact ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        // wash: everything is ours. card: only the card is; clicks anywhere else go to the windows underneath.
        mask: Region { item: ExitState.compact ? card : full }

        readonly property int maxChips: 6

        FocusScope {
            anchors.fill: parent
            focus: ExitState.shown
            Keys.onEscapePressed: ExitState.dismiss()

            Item { id: full; anchors.fill: parent }

            // =============================================================================== the ink wash
            Item {
                id: wash
                anchors.fill: parent
                opacity: ExitState.shown && !ExitState.compact ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutCubic } }

                // swallow clicks so nothing underneath is touched while the screen is up
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true }

                Rectangle {
                    anchors.fill: parent
                    color: Theme.bg
                    // the ink fills the last bit once everything is closed
                    opacity: ExitState.phase === "finishing" ? 1.0 : 0.94
                    Behavior on opacity { NumberAnimation { duration: Theme.durSlow * 2; easing.type: Easing.OutCubic } }
                }

                Column {
                    id: stack
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -36
                    spacing: 0

                    // ---- the seal, with a stepped halo
                    Item {
                        id: sealBox
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 100
                        height: 100

                        Repeater {
                            model: 3
                            Rectangle {
                                required property int index
                                anchors.centerIn: parent
                                width: sealBox.width + (3 - index) * 28
                                height: width
                                radius: Theme.rLg + (3 - index) * 12
                                color: Theme.alpha(Theme.accent, 0.02 + index * 0.02)
                            }
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.rLg
                            color: Theme.accent
                            Text {
                                anchors.centerIn: parent
                                text: "紅"
                                font.family: Theme.fontDisplay
                                font.pixelSize: 62
                                font.weight: Font.Bold
                                color: Theme.inkOnAccent
                            }
                        }

                        // a slow breath while we wait; still once everything is closed or when motion is reduced
                        SequentialAnimation {
                            loops: Animation.Infinite
                            running: wash.opacity > 0.5 && !Theme.reduceMotion && ExitState.phase !== "finishing" && ExitState.phase !== "failed"
                            onStopped: sealBox.scale = 1
                            NumberAnimation { target: sealBox; property: "scale"; from: 1; to: 1.035; duration: 1400; easing.type: Easing.InOutSine }
                            NumberAnimation { target: sealBox; property: "scale"; from: 1.035; to: 1; duration: 1400; easing.type: Easing.InOutSine }
                        }
                    }

                    Item { width: 1; height: Theme.s6 + Theme.s2 }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: ExitState.title
                        font.family: Theme.fontUi
                        font.pixelSize: 28
                        color: Theme.text
                    }

                    Item { width: 1; height: Theme.s3 }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(560, win.width - 64)
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: ExitState.line
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.fsBase + 1
                        color: Theme.muted
                    }

                    Item { width: 1; height: Theme.s4 + Theme.s1 }

                    // ---- progress: a hairline
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 240
                        height: 2
                        radius: 1
                        color: Theme.raised
                        visible: ExitState.phase !== "failed"
                        Rectangle {
                            height: parent.height
                            radius: 1
                            color: Theme.accent
                            width: parent.width * (ExitState.phase === "finishing" ? 1 : (ExitState.total > 0 ? ExitState.gone / ExitState.total : 0))
                            Behavior on width { NumberAnimation { duration: Theme.durBase * 2; easing.type: Easing.OutCubic } }
                        }
                    }

                    Item { width: 1; height: Theme.s6 }

                    // ---- one chip per app
                    Row {
                        id: chipRow
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: Theme.s2
                        visible: ExitState.phase !== "failed"

                        Repeater {
                            model: Math.min(ExitState.apps.length, win.maxChips)
                            delegate: Rectangle {
                                id: chip
                                required property int index
                                readonly property var app: ExitState.apps[index] || ({ name: "", cls: "", state: "gone" })
                                readonly property string icon: IconResolver.source(Wm.iconName({ cls: app.cls }))

                                height: 28
                                width: chipRowInner.implicitWidth + Theme.s3 * 2
                                radius: height / 2
                                color: Theme.raised
                                border.width: app.state === "new" ? 1 : 0
                                border.color: Theme.accent
                                opacity: app.state === "gone" ? 0.35 : 1
                                Behavior on opacity { NumberAnimation { duration: Theme.durSlow; easing.type: Easing.OutCubic } }

                                Row {
                                    id: chipRowInner
                                    anchors.centerIn: parent
                                    spacing: Theme.s2
                                    Image {
                                        visible: chip.icon !== ""
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 14
                                        height: 14
                                        sourceSize: Qt.size(28, 28)
                                        source: chip.icon
                                        asynchronous: true
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: chip.app.name
                                        textFormat: Text.PlainText
                                        font.family: Theme.fontUi
                                        font.pixelSize: Theme.fsSmall + 1
                                        font.strikeout: chip.app.state === "gone"
                                        color: chip.app.state === "new" ? Theme.accentText : Theme.text2
                                    }
                                }
                            }
                        }

                        // more apps than chips
                        Rectangle {
                            visible: ExitState.apps.length > win.maxChips
                            height: 28
                            width: moreText.implicitWidth + Theme.s3 * 2
                            radius: 14
                            color: Theme.raised
                            Text {
                                id: moreText
                                anchors.centerIn: parent
                                text: "+" + (ExitState.apps.length - win.maxChips)
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.fsSmall + 1
                                color: Theme.muted
                            }
                        }
                    }

                    Item { width: 1; height: Theme.s3; visible: ExitState.preview }
                    Text {
                        visible: ExitState.preview
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Preview: nothing is being closed"
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.fsSmall
                        color: Theme.muted
                    }
                }

                // ---- Cancel and Force quit, quiet, near the bottom
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Math.round(parent.height * 0.12)
                    spacing: Theme.s3
                    visible: ExitState.canCancel

                    Btn {
                        width: 128
                        height: 36
                        center: true
                        flat: true
                        text: ExitState.phase === "failed" || ExitState.stuck ? "Close" : "Cancel"
                        onClicked: ExitState.cancel()
                    }
                    Btn {
                        visible: !ExitState.committed && (ExitState.phase === "closing" || ExitState.phase === "waiting")
                        width: 168
                        height: 36
                        center: true
                        enabled: ExitState.canForce
                        checked: ExitState.forceArmed
                        text: ExitState.forceArmed ? "Really force quit?"
                            : ExitState.canForce ? "Force quit"
                            : "Force quit in " + ExitState.forceIn + " s"
                        onClicked: ExitState.forceClick()
                    }
                }
            }

            // =============================================================================== the small card
            Rectangle {
                id: card
                width: 360
                height: cardCol.implicitHeight + Theme.s4 * 2
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 48
                radius: Theme.rLg
                color: Theme.panelBg
                border.width: 2
                border.color: Theme.accent
                opacity: ExitState.compact ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } }

                Column {
                    id: cardCol
                    x: Theme.s4
                    y: Theme.s4
                    width: parent.width - Theme.s4 * 2
                    spacing: Theme.s3

                    Row {
                        spacing: Theme.s3
                        Rectangle {
                            width: 36
                            height: 36
                            radius: Theme.rMd
                            color: Theme.accent
                            Text {
                                anchors.centerIn: parent
                                text: "紅"
                                font.family: Theme.fontDisplay
                                font.pixelSize: 22
                                font.weight: Font.Bold
                                color: Theme.inkOnAccent
                            }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: cardCol.width - 36 - Theme.s3
                            spacing: 1
                            Text {
                                width: parent.width
                                text: ExitState.title
                                elide: Text.ElideRight
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.fsBase + 3
                                color: Theme.text
                            }
                            Text {
                                width: parent.width
                                text: ExitState.line
                                elide: Text.ElideRight
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.fsSmall + 1
                                color: Theme.muted
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 2
                        radius: 1
                        color: Theme.raised
                        Rectangle {
                            height: parent.height
                            radius: 1
                            color: Theme.accent
                            width: parent.width * (ExitState.total > 0 ? ExitState.gone / ExitState.total : 0)
                            Behavior on width { NumberAnimation { duration: Theme.durBase * 2; easing.type: Easing.OutCubic } }
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: Theme.s2
                        Btn {
                            width: (parent.width - Theme.s2) / 2
                            height: 32
                            center: true
                            flat: true
                            text: "Cancel"
                            onClicked: ExitState.cancel()
                        }
                        Btn {
                            width: (parent.width - Theme.s2) / 2
                            height: 32
                            center: true
                            enabled: ExitState.canForce
                            checked: ExitState.forceArmed
                            text: ExitState.forceArmed ? "Really force quit?"
                                : ExitState.canForce ? "Force quit"
                                : "Force quit in " + ExitState.forceIn + " s"
                            onClicked: ExitState.forceClick()
                        }
                    }
                }
            }
        }
    }
}
