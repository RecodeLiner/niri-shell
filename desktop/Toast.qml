import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: popup
    required property var note
    required property var colors
    anchors { right: true; top: true }
    margins { right: 12; top: 12 }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"
    implicitWidth: 384
    implicitHeight: body.implicitHeight
    Notice {
        id: body
        width: parent.width
        colors: popup.colors
        note: popup.note
    }
}
