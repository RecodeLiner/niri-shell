pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts

Item {
    id: page
    required property var settings
    required property var colors
    required property var host
    readonly property bool dialogOpen: picker.visible || accentDialog.visible
    implicitWidth: content.implicitWidth
    implicitHeight: content.implicitHeight

    component StyleRow: RowLayout {
        id: row
        required property string title
        required property string unit
        required property int current
        required property int maximum
        signal previewValue(int next)
        Layout.fillWidth: true
        Text {
            Layout.preferredWidth: 154
            text: row.title
            color: page.colors.ink
            font.pixelSize: 14
        }
        Slider {
            Layout.fillWidth: true
            Accessible.name: row.title
            from: 0
            to: row.maximum
            stepSize: 1
            snapMode: Slider.SnapAlways
            value: row.current
            palette: page.colors.controls
            onMoved: {
                row.previewValue(Math.round(value))
                if (!pressed) page.settings.saveStyle()
            }
            onPressedChanged: if (!pressed) page.settings.saveStyle()
        }
        Text {
            Layout.preferredWidth: 52
            horizontalAlignment: Text.AlignRight
            text: row.current + row.unit
            color: page.colors.ink
        }
    }

    ColorDialog {
        id: accentDialog
        parentWindow: page.host
        title: Language.textFor("appearancePage", "accentColor")
        options: ColorDialog.DontUseNativeDialog
        onAccepted: page.settings.setManual(selectedColor.toString())
    }

    FileDialog {
        id: picker
        parentWindow: page.host
        title: Language.textFor("appearancePage", "chooseWallpaper")
        fileMode: FileDialog.OpenFile
        nameFilters: [Language.textFor("appearancePage", "images") + " (*.svg *.png *.jpg *.jpeg *.webp *.bmp *.gif)"]
        property string targetMode: ""
        function choose(mode) {
            targetMode = mode
            open()
        }
        onAccepted: page.settings.chooseWallpaper(targetMode, selectedFile.toString())
    }

    WallpaperSampler {
        source: page.settings.pendingImage
        onSampled: (source, color) => page.settings.finishSample(source, color)
    }

    ColumnLayout {
        id: content
        anchors.fill: parent
        spacing: 12

        ThemePicker {
            Layout.fillWidth: true
            colors: page.colors
            settings: page.settings
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            uniformCellSizes: true
            spacing: 14
            Repeater {
                model: ["light", "dark"]
                delegate: ColumnLayout {
                    id: card
                    required property string modelData
                    readonly property string custom: page.settings.wallpapers[modelData].source
                    readonly property bool active: page.settings.activeMode === modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 5
                    Text {
                        text: Language.textFor("themePicker", card.modelData)
                        color: card.active ? page.colors.accent : page.colors.ink
                        font.weight: Font.DemiBold
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: 82
                        color: page.colors.raised
                        clip: true
                        Image {
                            id: preview
                            anchors.fill: parent
                            source: card.custom || page.settings.defaultImage(card.modelData)
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 640
                            asynchronous: true
                            retainWhileLoading: true
                            autoTransform: true
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: preview.status === Image.Error
                            text: Language.textFor("appearancePage", "imageUnavailable")
                            color: page.colors.muted
                        }
                        Rectangle {
                            anchors.fill: parent
                            color: "transparent"
                            border.width: card.active ? 2 : 0
                            border.color: page.colors.accent
                        }
                        MouseArea {
                            anchors.fill: parent
                            enabled: !page.settings.busy
                            cursorShape: Qt.PointingHandCursor
                            onClicked: picker.choose(card.modelData)
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Chip {
                            colors: page.colors
                            enabled: !page.settings.busy
                            label: Language.textFor("appearancePage", "browseWallpaper")
                            onClicked: picker.choose(card.modelData)
                        }
                        Item { Layout.fillWidth: true }
                        Chip {
                            colors: page.colors
                            visible: !!card.custom
                            enabled: !page.settings.busy
                            label: Language.textFor("appearancePage", "mountains")
                            onClicked: page.settings.setWallpaper(card.modelData)
                        }
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: Language.textFor("appearancePage", "accentColor")
            color: page.colors.ink
            font.weight: Font.DemiBold
        }
        RowLayout {
            Layout.fillWidth: true
            Rectangle {
                implicitWidth: 24
                implicitHeight: 24
                radius: 6
                color: page.colors.accent
            }
            Chip {
                colors: page.colors
                label: Language.textFor("appearancePage", "fromWallpaper")
                selected: !page.settings.manual
                onClicked: page.settings.setManual("")
            }
            Chip {
                colors: page.colors
                label: Language.textFor("appearancePage", "chooseColor")
                onClicked: {
                    accentDialog.selectedColor = page.settings.accent || page.colors.accent
                    accentDialog.open()
                }
            }
            TextField {
                id: hex
                palette: page.colors.controls
                Layout.preferredWidth: 110
                Layout.fillWidth: true
                text: page.settings.manual
                placeholderText: "#94c8ff"
                validator: RegularExpressionValidator { regularExpression: /#[0-9a-fA-F]{6}/ }
                selectByMouse: true
                Accessible.name: Language.textFor("appearancePage", "customHex")
                color: page.colors.ink
                background: Rectangle { radius: 8; color: page.colors.raised }
                onAccepted: page.settings.setManual(text)
            }
            Chip {
                colors: page.colors
                enabled: hex.acceptableInput
                label: Language.textFor("appearancePage", "apply")
                onClicked: page.settings.setManual(hex.text)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: Language.textFor("appearancePage", "panelAndMenus")
                color: page.colors.ink
                font.weight: Font.DemiBold
            }
            Chip {
                colors: page.colors
                label: Language.textFor("appearancePage", "reset")
                onClicked: page.settings.resetStyle()
            }
        }
        StyleRow {
            title: Language.textFor("appearancePage", "transparency")
            unit: " %"
            current: page.settings.transparency
            maximum: page.settings.maxTransparency
            onPreviewValue: next => page.settings.transparency = next
        }
        StyleRow {
            title: Language.textFor("appearancePage", "radius")
            unit: " px"
            current: page.settings.panelRadius
            maximum: page.settings.maxRadius
            onPreviewValue: next => page.settings.panelRadius = next
        }
    }
}
