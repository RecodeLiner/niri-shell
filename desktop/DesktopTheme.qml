import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: theme
    required property bool dark
    readonly property string helper: Quickshell.env("NIRI_DESKTOP_THEME") || ""
    // Coalesce initial timezone lookup and rapid changes in Settings.
    onDarkChanged: debounce.restart()
    Component.onCompleted: debounce.restart()
    Timer {
        id: debounce
        interval: 250
        onTriggered: {
            if (!theme.helper || writer.running) return
            writer.variant = theme.dark ? "dark" : "light"
            writer.exec([theme.helper, writer.variant])
        }
    }
    Process {
        id: writer
        property string variant
        onExited: code => {
            if (code !== 0) console.warn("Desktop theme update failed", variant, code)
            if (variant !== (theme.dark ? "dark" : "light")) debounce.restart()
        }
    }
}
