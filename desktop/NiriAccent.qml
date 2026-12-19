import QtQuick
import Quickshell
import Quickshell.Io

FileView {
    required property color accent
    path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")
        + "/niri/accent.kdl"
    blockLoading: true
    blockWrites: true
    atomicWrites: true
    printErrors: false
    function syncAccent() {
        const config = 'layout { focus-ring { active-color "' + accent.toString() + '"; }; }\n'
        if (text() !== config) setText(config)
        const keyboard = Quickshell.env("NIRI_KEYBOARD_COLOR")
        if (keyboard) Quickshell.execDetached([keyboard, accent.toString()])
    }
    Component.onCompleted: Qt.callLater(syncAccent)
    onAccentChanged: Qt.callLater(syncAccent)
    onSaveFailed: error => console.warn("Cannot save Niri accent", path, error)
}
