import QtQuick
import "."

Rectangle {
    id: panel
    property var app
    property int tab: 0
    property alias segSlot: segSlot
    property alias dockSlot: dockSlot
    readonly property bool manualExposure: app.values.auto_exposure === 1
    readonly property bool manualWhite: app.values.white_balance_automatic === 0
    radius: Theme.rLg
    color: CameraColors.bg
    border { width: 1; color: CameraColors.border }
    Rectangle { x: 14; width: parent.width - 28; height: 2; color: CameraColors.accent }

    Column {
        id: head
        x: 14; y: 14; width: parent.width - 28; spacing: 10
        Item { id: segSlot; width: parent.width; height: 44 }
        Row {
            spacing: 4
            Repeater {
                model: ["Exposure", "Colour", "Assist"]
                Chip {
                    required property string modelData
                    required property int index
                    width: (head.width - 8) / 3
                    label: modelData; on: panel.tab === index; onClicked: panel.tab = index
                }
            }
        }
    }
    Flickable {
        anchors { top: head.bottom; bottom: dockSlot.top; left: head.left; right: head.right; topMargin: 12; bottomMargin: 8 }
        contentHeight: body.height
        clip: true
        Column {
            id: body
            width: parent.width
            spacing: 10

            Column {
                width: parent.width; spacing: 10; visible: panel.tab === 0
                Row {
                    spacing: 4; visible: panel.app.ctrls.auto_exposure !== undefined
                    Txt { width: 110; text: "Exposure"; anchors.verticalCenter: parent.verticalCenter }
                    Chip { label: "Auto"; on: !panel.manualExposure; onClicked: panel.app.setControl("auto_exposure", 3) }
                    Chip { label: "Manual"; on: panel.manualExposure; onClicked: panel.app.setControl("auto_exposure", 1) }
                }
                CamSlider {
                    app: panel.app; name: "exposure_time_absolute"; label: "Shutter"; log: true
                    shown: "1/" + Math.round(10000 / Math.max(1, value)) + " s"
                    active: panel.manualExposure; reason: "Set exposure to Manual to change"
                }
                Txt {
                    visible: panel.manualExposure && (panel.app.values.exposure_time_absolute ?? 0) > 333
                    text: "Slower than 1/30 s lowers the frame rate"; font.pixelSize: 11; color: CameraColors.muted
                }
                CamSlider { app: panel.app; name: "brightness"; label: "Brightness" }
                CamSlider { app: panel.app; name: "gamma"; label: "Gamma" }
                CamSlider { app: panel.app; name: "backlight_compensation"; label: "Backlight compensation" }
                Flow {
                    width: parent.width; spacing: 6
                    Chip {
                        visible: panel.app.ctrls.power_line_frequency !== undefined
                        readonly property int hz: panel.app.values.power_line_frequency ?? 0
                        label: "Flicker " + ["off", "50 Hz", "60 Hz"][hz]
                        onClicked: panel.app.setControl("power_line_frequency", (hz + 1) % 3)
                    }
                    Chip { label: panel.app.lowLight ? "Low light on" : "Low light off"; onClicked: panel.app.toggleLowLight() }
                }
            }
            Column {
                width: parent.width; spacing: 10; visible: panel.tab === 1
                Row {
                    spacing: 4; visible: panel.app.ctrls.white_balance_automatic !== undefined
                    Txt { width: 110; text: "White balance"; anchors.verticalCenter: parent.verticalCenter }
                    Chip { label: "Auto"; on: !panel.manualWhite; onClicked: panel.app.setControl("white_balance_automatic", 1) }
                    Chip { label: "Manual"; on: panel.manualWhite; onClicked: panel.app.setControl("white_balance_automatic", 0) }
                }
                CamSlider {
                    app: panel.app; name: "white_balance_temperature"; label: "Temperature"; suffix: " K"
                    active: panel.manualWhite; reason: "Set white balance to Manual to change"
                }
                CamSlider { app: panel.app; name: "contrast"; label: "Contrast" }
                CamSlider { app: panel.app; name: "saturation"; label: "Saturation" }
                CamSlider { app: panel.app; name: "hue"; label: "Hue" }
                CamSlider { app: panel.app; name: "sharpness"; label: "Sharpness" }
            }
            Flow {
                width: parent.width; spacing: 6; visible: panel.tab === 2
                Chip { label: panel.app.grid ? "Grid thirds" : "Grid off"; onClicked: { panel.app.grid = !panel.app.grid; panel.app.save(); } }
                Chip { label: panel.app.histogram ? "Histogram on" : "Histogram off"; onClicked: { panel.app.histogram = !panel.app.histogram; panel.app.save(); } }
                Chip { label: panel.app.timerSeconds ? "Timer " + panel.app.timerSeconds + " s" : "Timer off"; onClicked: panel.app.cycleTimer() }
                Chip { label: panel.app.mirror ? "Mirror on" : "Mirror off"; onClicked: { panel.app.mirror = !panel.app.mirror; panel.app.save(); } }
                Chip { visible: panel.app.video; label: panel.app.micLabel; onClicked: panel.app.toggleMic() }
                Chip { label: CameraColors.follow ? "Wallpaper colours on" : "Wallpaper colours off"
                       onClicked: { CameraColors.follow = !CameraColors.follow; panel.app.save(); } }
            }
            Chip { visible: panel.tab < 2; label: "Reset camera settings"; onClicked: panel.app.resetControls() }
        }
    }
    Item { id: dockSlot; anchors { left: head.left; right: head.right; bottom: parent.bottom; bottomMargin: 14 } height: 68 }
}
