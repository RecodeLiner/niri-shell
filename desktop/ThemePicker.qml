pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ColumnLayout {
    id: picker
    required property var settings
    required property var colors
    property string editing: settings.themeMode
    readonly property bool byTime: editing === "schedule"
    readonly property bool byPlace: editing === "coordinates"
    readonly property string pair: first.text.trim() + ";" + second.text.trim()
    readonly property bool valid: byTime
        ? colors.minutes(first.text.trim()) >= 0 && colors.minutes(second.text.trim()) >= 0
          && first.text.trim() !== second.text.trim()
        : !!colors.point(pair)
    function choose(mode) {
        editing = mode
        if (!byTime && !byPlace) {
            settings.setThemeMode(mode)
            return
        }
        const values = (byTime ? settings.schedule : settings.coordinates).split(";")
        first.text = values[0] || ""
        second.text = values[1] || ""
    }
    Component.onCompleted: {
        if (byTime || byPlace) choose(editing)
    }

    RowLayout {
        Layout.fillWidth: true
        Text {
            Layout.fillWidth: true
            text: Language.pick("Theme", "Тема")
            color: picker.colors.ink
            font.weight: Font.DemiBold
        }
        Repeater {
            model: ["auto", "light", "dark", "schedule", "coordinates"]
            Chip {
                required property string modelData
                required property int index
                colors: picker.colors
                label: Language.pick(["Auto", "Light", "Dark", "Schedule", "Location"],
                                     ["Авто", "Светлая", "Тёмная", "Время", "Координаты"])[index]
                selected: picker.editing === modelData
                onClicked: picker.choose(modelData)
            }
        }
    }
    component Field: TextField {
        Layout.fillWidth: true
        palette: picker.colors.controls
        selectByMouse: true
        maximumLength: picker.byTime ? 5 : 14
        Accessible.name: placeholderText
        background: Rectangle { radius: 8; color: picker.colors.raised }
        onAccepted: if (apply.enabled) apply.clicked(0)
    }
    RowLayout {
        visible: picker.byTime || picker.byPlace
        Layout.fillWidth: true
        Field {
            id: first
            placeholderText: picker.byTime ? Language.pick("Light HH:mm", "Светлая ЧЧ:ММ")
                                           : Language.pick("Latitude ±90°", "Широта ±90°")
        }
        Field {
            id: second
            placeholderText: picker.byTime ? Language.pick("Dark HH:mm", "Тёмная ЧЧ:ММ")
                                           : Language.pick("Longitude ±180°", "Долгота ±180°")
        }
        Chip {
            id: apply
            colors: picker.colors
            readonly property bool saved: picker.settings.themeMode === picker.editing
                && picker.pair === (picker.byTime ? picker.settings.schedule : picker.settings.coordinates)
            label: saved ? Language.pick("Applied", "Применено") : Language.pick("Apply", "Применить")
            enabled: picker.valid && !saved
            opacity: enabled ? 1 : 0.5
            onClicked: picker.settings.setThemeMode(picker.editing, picker.pair)
        }
    }
}
