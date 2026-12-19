import QtQuick
import QtQuick.Layouts

Rectangle {
    id: card
    required property var colors
    required property var note
    implicitHeight: content.implicitHeight + 24
    color: colors.raised
    radius: 12
    ColumnLayout {
        id: content
        x: 14
        y: 12
        width: card.width - 28
        spacing: 6
        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                color: card.colors.accent
                font.weight: Font.DemiBold
                text: card.note?.appName || Language.pick("Notification", "Уведомление")
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
            Chip { colors: card.colors; label: "✕"; onClicked: card.note?.dismiss() }
        }
        Text {
            Layout.fillWidth: true
            color: card.colors.ink
            text: card.note?.summary ?? ""
            font.weight: Font.DemiBold
            font.pixelSize: 15
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }
        Text {
            Layout.fillWidth: true
            color: card.colors.ink
            visible: text.length > 0
            text: card.note?.body ?? ""
            textFormat: Text.PlainText
            font.pixelSize: 14
            wrapMode: Text.Wrap
            maximumLineCount: 5
            elide: Text.ElideRight
        }
        Flow {
            Layout.fillWidth: true
            spacing: 4
            visible: buttons.count > 0
            Repeater {
                id: buttons
                model: card.note?.actions ?? []
                delegate: Chip {
                    required property var modelData
                    colors: card.colors
                    ink: colors.accent
                    label: (modelData.text || Language.pick("Open", "Открыть")).slice(0, 30)
                    onClicked: modelData.invoke()
                }
            }
        }
    }
}
