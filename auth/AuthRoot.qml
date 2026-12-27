pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: auth
    property string prompt: Language.textFor("auth", "password")
    property string status: ""
    property bool secret: true
    property bool waiting: false
    readonly property bool caps: indicator.active
    CapsIndicator { id: indicator }
    function refreshCaps() { indicator.refresh() }
    signal clearFields()
    FileView { id: colorFile; path: "/var/lib/niri-greeter/accent"; printErrors: false }
    readonly property color accent: /^#[0-9a-f]{6}$/i.test(colorFile.text().trim())
        ? colorFile.text().trim() : "#8e95ff"
    property string layout: ""
    NiriEvents {
        executable: Quickshell.env("LOGIN_NIRI") || "niri"
        onLayoutReceived: index => {
            auth.layout = index === 1 ? "RU" : "EN"
            auth.refreshCaps()
        }
    }
}
