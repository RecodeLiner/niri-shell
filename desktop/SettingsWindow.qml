pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell

Window {
    id: win
    required property var settings
    required property var colors
    property string section: "appearance"
    readonly property string icons: "file://" + Quickshell.env("NIRI_SETTINGS_ICONS") + "/"
    readonly property var sections: ["appearance", "network", "printers"]
    // Use the existing themed header instead of a second Qt Wayland title bar.
    flags: Qt.Window | Qt.FramelessWindowHint
    title: Language.textFor("settingsWindow", "title")
    color: colors.surface
    palette: colors.controls
    minimumWidth: Math.max(740, appearance.implicitWidth + 238)
    minimumHeight: Math.max(490, appearance.implicitHeight + 92)
    width: Math.max(840, minimumWidth)
    height: Math.max(590, minimumHeight)
    Shortcut {
        sequence: "Escape"
        enabled: win.active && !appearance.dialogOpen
        onActivated: win.close()
    }

    Item {
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: 64
        DragHandler {
            target: null
            onActiveChanged: if (active) win.startSystemMove()
        }
        TapHandler {
            onDoubleTapped: win.visibility === Window.Maximized ? win.showNormal() : win.showMaximized()
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 188
            color: win.colors.raised
            ColumnLayout {
                anchors { fill: parent; margins: 12 }
                spacing: 6
                Text {
                    Layout.leftMargin: 8
                    Layout.preferredHeight: 46
                    verticalAlignment: Text.AlignVCenter
                    text: win.title
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                    color: win.colors.ink
                }
                Repeater {
                    model: win.sections
                    Chip {
                        required property string modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        colors: win.colors
                        alignLeft: true
                        selected: win.section === modelData
                        icon: modelData === "network" ? Quickshell.iconPath("preferences-system-network")
                              : win.icons + (modelData === "appearance" ? "apps/preferences-desktop-wallpaper.svg" : "devices/printer.svg")
                        iconSize: 20
                        label: Language.textFor("settingsWindow", modelData)
                        onClicked: win.section = modelData
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 20
            spacing: 14
            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: Language.textFor("settingsWindow", win.section)
                    font.pixelSize: 21
                    font.weight: Font.DemiBold
                    color: win.colors.ink
                }
                Chip {
                    colors: win.colors
                    label: "×"
                    Accessible.name: Language.textFor("settingsWindow", "close")
                    onClicked: win.close()
                }
            }
            AppearancePage {
                id: appearance
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: win.section === "appearance"
                host: win
                settings: win.settings
                colors: win.colors
            }
            NetworkPage {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: win.section === "network"
                opened: win.active && win.section === "network"
                colors: win.colors
            }
            PrintersPage {
                icons: win.icons
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: win.section === "printers"
                opened: win.visible && win.section === "printers"
                colors: win.colors
            }
        }
    }

    // Keep native edge and corner resizing for floating windows.
    Repeater {
        model: [Qt.LeftEdge, Qt.RightEdge, Qt.TopEdge, Qt.BottomEdge]
        MouseArea {
            required property int modelData
            readonly property bool vertical: modelData === Qt.LeftEdge || modelData === Qt.RightEdge
            readonly property int edges: modelData | (vertical
                ? (mouseY < 10 ? Qt.TopEdge : mouseY > height - 10 ? Qt.BottomEdge : 0)
                : (mouseX < 10 ? Qt.LeftEdge : mouseX > width - 10 ? Qt.RightEdge : 0))
            width: vertical ? 5 : parent.width
            height: vertical ? parent.height : 5
            x: modelData === Qt.RightEdge ? parent.width - width : 0
            y: modelData === Qt.BottomEdge ? parent.height - height : 0
            hoverEnabled: true
            cursorShape: edges === modelData ? (vertical ? Qt.SizeHorCursor : Qt.SizeVerCursor)
                : edges === (Qt.LeftEdge | Qt.TopEdge) || edges === (Qt.RightEdge | Qt.BottomEdge)
                  ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
            onPressed: win.startSystemResize(edges)
        }
    }
}
