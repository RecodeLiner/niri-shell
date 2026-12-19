import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: view
    required property var colors
    property date today: new Date()
    property int offset: 0
    readonly property date first: new Date(today.getFullYear(), today.getMonth() + offset, 1, 12)
    readonly property int leading: (first.getDay() + 6) % 7
    readonly property var locale: Qt.locale(Language.pick("en_GB", "ru_RU"))
    spacing: 4
    onVisibleChanged: if (visible) {
        const now = new Date()
        if (now.toDateString() !== today.toDateString()) today = now
        offset = 0
    }
    Timer {
        running: view.visible
        repeat: true
        interval: 10000
        onTriggered: {
            const now = new Date()
            if (now.toDateString() !== view.today.toDateString()) view.today = now
        }
    }
    RowLayout {
        Layout.fillWidth: true
        Text {
            Layout.fillWidth: true
            color: view.colors.ink
            font.pixelSize: 16
            font.weight: Font.DemiBold
            text: {
                const month = view.locale.standaloneMonthName(view.first.getMonth())
                return month.charAt(0).toUpperCase() + month.slice(1) + " " + view.first.getFullYear()
            }
        }
        Chip {
            colors: view.colors
            label: "‹"
            Accessible.name: Language.pick("Previous month", "Предыдущий месяц")
            onClicked: view.offset--
        }
        Chip {
            colors: view.colors
            label: Language.pick("Today", "Сегодня")
            ink: colors.accent
            onClicked: view.offset = 0
        }
        Chip {
            colors: view.colors
            label: "›"
            Accessible.name: Language.pick("Next month", "Следующий месяц")
            onClicked: view.offset++
        }
    }
    GridLayout {
        columns: 7
        uniformCellWidths: true
        uniformCellHeights: true
        Layout.fillWidth: true
        Layout.fillHeight: true
        rowSpacing: 1
        columnSpacing: 1
        Repeater {
            model: 49
            delegate: Item {
                required property int index
                Layout.fillWidth: true
                Layout.fillHeight: true
                readonly property bool heading: index < 7
                readonly property date day: new Date(view.first.getFullYear(), view.first.getMonth(),
                                                     index - 6 - view.leading, 12)
                readonly property bool current: !heading && day.toDateString() === view.today.toDateString()
                Rectangle {
                    anchors.centerIn: parent
                    width: Math.min(parent.width, parent.height, 32)
                    height: width
                    radius: width / 2
                    visible: parent.current
                    color: view.colors.accent
                }
                Text {
                    anchors.centerIn: parent
                    text: parent.heading ? view.locale.dayName((parent.index + 1) % 7, Locale.ShortFormat)
                                         : parent.day.getDate()
                    font.pixelSize: parent.heading ? 12 : 14
                    font.weight: parent.current || parent.heading ? Font.DemiBold : Font.Normal
                    color: parent.current ? view.colors.surface
                         : !parent.heading && parent.day.getMonth() !== view.first.getMonth() ? view.colors.muted
                         : parent.index % 7 >= 5 ? view.colors.warning : view.colors.ink
                }
            }
        }
    }
}
