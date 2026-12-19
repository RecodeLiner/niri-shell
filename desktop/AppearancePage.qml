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
        title: Language.pick("Accent color", "Акцентный цвет")
        options: ColorDialog.DontUseNativeDialog
        onAccepted: page.settings.setManual(selectedColor.toString())
    }

    FileDialog {
        id: picker
        parentWindow: page.host
        title: Language.pick("Choose wallpaper", "Выбрать обои")
        fileMode: FileDialog.OpenFile
        nameFilters: [Language.pick("Images", "Изображения") + " (*.svg *.png *.jpg *.jpeg *.webp *.bmp *.gif)"]
        onAccepted: page.settings.pendingImage = selectedFile.toString()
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

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 76
            radius: 12
            color: page.colors.raised
            clip: true

            WallpaperSampler {
                source: page.settings.pendingImage
                onSampled: (source, color) => page.settings.finishSample(source, color)
            }

            Image {
                id: preview
                anchors.fill: parent
                source: page.settings.wallpaper || Qt.resolvedUrl("mountains.svg")
                fillMode: page.settings.wallpaper ? Image.PreserveAspectCrop : Image.Stretch
                sourceSize.width: 640
                asynchronous: true
                autoTransform: true
            }
            Text {
                anchors.centerIn: parent
                visible: preview.status === Image.Null || preview.status === Image.Error
                text: preview.status === Image.Error
                    ? Language.pick("Image unavailable", "Изображение недоступно")
                    : Language.pick("Solid background", "Однотонный фон")
                color: page.colors.muted
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Chip {
                colors: page.colors
                enabled: !page.settings.busy
                label: Language.pick("Choose wallpaper…", "Выбрать обои…")
                onClicked: picker.open()
            }
            Chip {
                colors: page.colors
                visible: !!page.settings.wallpaper
                enabled: !page.settings.busy
                label: Language.pick("Mountains", "Горы")
                onClicked: page.settings.clearWallpaper()
            }
            Item { Layout.fillWidth: true }
        }

        Text {
            Layout.fillWidth: true
            text: Language.pick("Accent color", "Акцентный цвет")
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
                label: Language.pick("From wallpaper", "Из обоев")
                selected: !page.settings.manual
                onClicked: page.settings.setManual("")
            }
            Chip {
                colors: page.colors
                label: Language.pick("Choose color…", "Выбрать цвет…")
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
                Accessible.name: Language.pick("Custom accent in hex", "Свой акцент в HEX")
                color: page.colors.ink
                background: Rectangle { radius: 8; color: page.colors.raised }
                onAccepted: page.settings.setManual(text)
            }
            Chip {
                colors: page.colors
                enabled: hex.acceptableInput
                label: Language.pick("Apply", "Применить")
                onClicked: page.settings.setManual(hex.text)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: Language.pick("Panel and menus", "Панель и меню")
                color: page.colors.ink
                font.weight: Font.DemiBold
            }
            Chip {
                colors: page.colors
                label: Language.pick("Reset style", "Сбросить стиль")
                onClicked: page.settings.resetStyle()
            }
        }
        StyleRow {
            title: Language.pick("Transparency", "Прозрачность")
            unit: " %"
            current: page.settings.transparency
            maximum: page.settings.maxTransparency
            onPreviewValue: next => page.settings.transparency = next
        }
        StyleRow {
            title: Language.pick("Corner radius", "Скругление углов")
            unit: " px"
            current: page.settings.panelRadius
            maximum: page.settings.maxRadius
            onPreviewValue: next => page.settings.panelRadius = next
        }
    }
}
