import QtQuick
import "."

// A floating card that is exactly as tall as its content needs. Only when the content is taller than the room
// the host leaves does the body scroll (the header stays put). Use it for every pop-up panel in the camera app.
//
//   FloatPanel {
//       anchors { right: parent.right; rightMargin: 12 }   // sideways placement is the host's job
//       topClear: 68; bottomClear: 12                      // space to keep free above and below
//       shown: someFlag                                    // fades and slides in and out
//       header: Row { ... }                                // optional; stays visible while the body scrolls
//       Column { ... }                                     // the body: anything that sizes itself
//   }
//
// Up and down it centres itself in the host and slides only as far as needed to stay between topClear and
// bottomClear. A host that sets its own `y` or top/bottom anchors overrides that.
Rectangle {
    id: root

    default property alias content: body.data
    property alias header: headerSlot.data
    property alias spacing: body.spacing

    property bool shown: true
    property real topClear: 12
    property real bottomClear: 12
    property real slideFrom: 12          // px it travels while fading (positive = in from the right)

    readonly property real pad: 14
    readonly property real gap: 12
    readonly property real hostHeight: parent ? parent.height : 0
    // what the content needs, eased so that a tab change or a control appearing does not jump
    readonly property real wanted: pad + headerSlot.height + (headerSlot.height > 0 ? gap : 0) + body.height + pad
    property real wantedShown: wanted
    Behavior on wantedShown { NumberAnimation { duration: Theme.durBase; easing.type: Easing.OutCubic } }
    readonly property real room: Math.max(0, hostHeight - topClear - bottomClear)
    readonly property bool scrolls: wanted > room + 0.5

    width: 300
    height: Math.min(wantedShown, room)
    y: Math.max(topClear, Math.min((hostHeight - height) / 2, hostHeight - bottomClear - height))

    radius: Theme.rLg
    color: CameraColors.sheet
    border { width: 1; color: CameraColors.border }

    opacity: shown ? 1 : 0
    visible: opacity > 0
    enabled: shown
    Behavior on opacity { NumberAnimation { duration: Theme.durBase } }
    transform: Translate { x: (1 - root.opacity) * root.slideFrom }

    // the header stays where it is; its height is whatever the host puts in it
    Item {
        id: headerSlot
        x: root.pad; y: root.pad
        width: root.width - root.pad * 2
        height: childrenRect.height
    }

    Flickable {
        id: scroller
        anchors {
            top: headerSlot.bottom; topMargin: headerSlot.height > 0 ? root.gap : 0
            bottom: parent.bottom; bottomMargin: root.pad
            left: headerSlot.left; right: headerSlot.right
        }
        contentWidth: width
        contentHeight: body.height
        interactive: root.scrolls
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: body
            width: scroller.width
            spacing: 10
        }
    }

    Rectangle {   // where you are in the list, shown only while it scrolls
        visible: root.scrolls
        x: root.width - 8
        y: scroller.y + scroller.height * scroller.visibleArea.yPosition
        width: 3; radius: 1.5
        height: Math.max(16, scroller.height * scroller.visibleArea.heightRatio)
        color: CameraColors.muted
        opacity: 0.7
    }
}
