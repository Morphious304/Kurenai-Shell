pragma Singleton
import QtQuick
import Quickshell

// Shell (wallpaper) colours, or the built-in KURENAI ones, without editing Theme.qml.
Singleton {
    property bool follow: true
    readonly property color bg: follow ? Theme.bg : Theme.defaults.bg
    readonly property color surface: follow ? Theme.surface : Theme.defaults.surface
    readonly property color panelBg: follow ? Theme.panelBg : Theme.defaults.panelBg
    readonly property color text: follow ? Theme.text : Theme.defaults.text
    readonly property color muted: follow ? Theme.muted : Theme.defaults.muted
    readonly property color accent: follow ? Theme.accent : Theme.defaults.accent
    readonly property color inkOnAccent: follow ? Theme.inkOnAccent : Theme.defaults.inkOnAccent
    readonly property color border: follow ? Theme.border : Theme.defaults.border
    readonly property color floating: Theme.alpha(bg, 0.85)   // controls that float over the picture
    readonly property color sheet: Theme.alpha(bg, 0.95)      // floating menus: nearly solid, so small text stays readable
}
