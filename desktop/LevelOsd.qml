import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: osd
    required property var colors
    property int level: 0
    property string kind: ""
    function showLevel(kind, percent) {
        osd.kind = kind
        level = Math.round(percent)
        hide.restart()
    }

    anchors.bottom: true
    margins.bottom: 78
    implicitWidth: 276
    implicitHeight: 50
    visible: hide.running
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}
    color: "transparent"
    Timer { id: hide; interval: 1350 }
    Rectangle {
        anchors.fill: parent
        color: osd.colors.surface
        radius: osd.colors.panelRadius
        border.color: osd.colors.raised
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 12
            Shape {
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: "transparent"
                    strokeColor: osd.colors.ink
                    strokeWidth: 1.7
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathSvg {
                        path: osd.kind === "brightness"
                            ? "M15 11a4 4 0 1 1-8 0a4 4 0 1 1 8 0 M11 1v2 M11 19v2 M1 11h2 M19 11h2"
                                + " M4 4l1.5 1.5 M16.5 16.5L18 18 M4 18l1.5-1.5 M16.5 5.5L18 4"
                            : "M2 8h4l5-4v14l-5-4H2Z " + (osd.kind === "muted"
                                ? "M15 9l5 5 M15 14l5-5" : "M15 8q3 3 0 6 M18 5q5 6 0 12")
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 6
                radius: 3
                color: osd.colors.raised
                Rectangle {
                    height: parent.height
                    width: parent.width * Math.min(1, Math.max(0, osd.level / 100))
                    radius: parent.radius
                    color: osd.colors.accent
                }
            }
            Text {
                Layout.preferredWidth: 44
                horizontalAlignment: Text.AlignRight
                font.pixelSize: 14
                font.weight: Font.DemiBold
                color: osd.colors.ink
                text: osd.level + "%"
            }
        }
    }
}
