import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: theme
    required property bool dark
    required property string mode
    required property string accent

    // The files belong to the user, but the greeter directory belongs to root.
    // Write in place so the file owner and permissions stay unchanged.
    component LoginSetting: FileView {
        required property string value
        atomicWrites: false
        blockLoading: true
        blockWrites: true
        function sync() {
            if (path && value && text().trim() !== value) setText(value + "\n")
        }
        Component.onCompleted: Qt.callLater(sync)
        onValueChanged: Qt.callLater(sync)
        onSaveFailed: error => console.warn("Cannot update greeter setting", path, error)
    }
    LoginSetting {
        path: Quickshell.env("NIRI_LOGIN_ACCENT_FILE") || ""
        value: /^#[0-9a-f]{6}$/i.test(theme.accent) ? theme.accent : ""
    }
    LoginSetting {
        path: Quickshell.env("NIRI_LOGIN_MODE_FILE") || ""
        value: ["auto", "dark", "light"].includes(theme.mode) ? theme.mode : ""
    }

    onDarkChanged: debounce.restart()
    Component.onCompleted: debounce.restart()
    Timer {
        id: debounce
        interval: 250
        onTriggered: {
            if (writer.running) return
            writer.variant = theme.dark ? "dark" : "light"
            writer.exec(["systemctl", "--user", "start", "niri-theme-" + writer.variant + ".service"])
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
