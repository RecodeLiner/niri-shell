pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell

Window {
    id: win
    required property var settings
    required property var colors
    property int section: 0
    readonly property string icons: "file://" + Quickshell.env("NIRI_SETTINGS_ICONS") + "/"
    readonly property var labels: [Language.textFor("settingsWindow", "appearance"),
                                   Language.textFor("settingsWindow", "printers")]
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
                    model: win.labels
                    Chip {
                        required property int index
                        required property string modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        colors: win.colors
                        alignLeft: true
                        selected: win.section === index
                        icon: win.icons + (index === 0 ? "apps/preferences-desktop-wallpaper.svg" : "devices/printer.svg")
                        iconSize: 20
                        label: modelData
                        onClicked: win.section = index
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
                    text: win.labels[win.section]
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
                visible: win.section === 0
                host: win
                settings: win.settings
                colors: win.colors
            }
            PrintersPage {
                icons: win.icons
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: win.section === 1
                opened: win.visible && win.section === 1
                colors: win.colors
            }
        }
    }
}
