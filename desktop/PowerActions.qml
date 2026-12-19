import QtQuick
import QtQuick.Layouts
import Quickshell

RowLayout {
    id: actions
    required property var colors
    signal execute(var command)
    property var pending: null
    readonly property var choices: [
        [Language.pick("Sleep", "Сон"), "suspend", "system-suspend"],
        [Language.pick("Restart", "Перезагрузка"), "reboot", "system-reboot"],
        [Language.pick("Shut down", "Выключение"), "poweroff", "system-shutdown"]
    ]
    spacing: 6
    // A double-click on Shut down must not also confirm it.
    Timer { id: guardClick; interval: 450 }
    onVisibleChanged: if (!visible) pending = null
    Repeater {
        model: actions.choices
        delegate: Chip {
            required property var modelData
            visible: !actions.pending
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            colors: actions.colors
            label: modelData[0]
            centerLabelInk: true
            icon: Quickshell.iconPath(modelData[2])
            onClicked: { guardClick.restart(); actions.pending = modelData }
        }
    }
    Text {
        visible: !!actions.pending
        Layout.fillWidth: true
        text: (actions.pending?.[0] ?? "") + "?"
        color: actions.colors.ink
        elide: Text.ElideRight
    }
    Chip {
        visible: !!actions.pending
        colors: actions.colors
        Layout.preferredHeight: 34
        label: Language.pick("Cancel", "Отмена")
        onClicked: actions.pending = null
    }
    Chip {
        visible: !!actions.pending
        colors: actions.colors
        Layout.preferredHeight: 34
        label: Language.pick("Confirm", "Подтвердить")
        ink: actions.colors.warning
        onClicked: {
            if (!actions.pending || guardClick.running) return
            const command = actions.pending[1]
            actions.pending = null
            actions.execute(["systemctl", command])
        }
    }
}
