import QtQuick
import QtQuick.Layouts
import Quickshell

PopupWindow {
    id: popup
    required property var panel
    required property var colors
    required property var pins
    property var app: null
    property var win: null
    readonly property bool pinned: !!app && !!pins.ids?.includes(app.id)
    property bool confirming: false
    signal forceQuit(var win)
    signal closeWindow(var windowId)
    signal focusWindow(var windowId)
    signal newWindow(var app)
    visible: false
    grabFocus: true
    anchor.window: panel
    anchor.edges: Edges.Top
    anchor.gravity: Edges.Top
    implicitWidth: 248
    implicitHeight: actions.implicitHeight + 16
    color: "transparent"

    function openFor(button, entry, windowInfo) {
        confirming = false
        app = entry
        win = windowInfo
        anchor.rect.x = Math.round(button.mapToItem(panel.contentItem, button.width / 2, 0).x)
        visible = true
    }

    component Rule: Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 6
        Layout.rightMargin: 6
        implicitHeight: 1
        color: Qt.alpha(popup.colors.muted, 0.35)
    }
    component ActionRow: Chip {
        Layout.fillWidth: true
        Layout.preferredHeight: 34
        colors: popup.colors
        alignLeft: true
        iconSize: 20
        iconTint: Qt.colorEqual(ink, colors.warning) ? colors.warning : colors.accent
    }

    Rectangle {
        anchors.fill: parent
        color: popup.colors.surfaceBackground
        border.color: popup.colors.raised
        radius: popup.colors.panelRadius
        focus: true
        Keys.onEscapePressed: popup.visible = false
        ColumnLayout {
            id: actions
            anchors.fill: parent
            anchors.margins: 8
            spacing: 3
            Text {
                Layout.fillWidth: true
                Layout.margins: 6
                text: popup.win?.title || popup.app?.name || popup.win?.app_id || ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.pixelSize: 13
                color: popup.colors.muted
            }
            Rule {}
            ActionRow {
                visible: !!popup.win
                icon: Quickshell.iconPath("window-restore")
                label: Language.pick("Switch to window", "Перейти к окну")
                onClicked: {
                    popup.visible = false
                    popup.focusWindow(popup.win.id)
                }
            }
            Rule { visible: !!popup.win && !!popup.app }
            ActionRow {
                icon: Quickshell.iconPath("document-open")
                visible: !!popup.app
                label: popup.win ? Language.pick("New window", "Новое окно") : Language.pick("Open", "Открыть")
                onClicked: {
                    popup.visible = false
                    popup.newWindow(popup.app)
                }
            }
            Rule { visible: pinAction.visible }
            ActionRow {
                id: pinAction
                icon: Quickshell.iconPath(popup.pinned ? "window-unpin" : "window-pin")
                visible: !!popup.app && !!popup.pins.ids
                label: popup.pinned ? Language.pick("Remove shortcut", "Убрать из ярлыков")
                                    : Language.pick("Add shortcut", "Добавить в ярлыки")
                onClicked: {
                    popup.visible = false
                    popup.pins.toggle(popup.app.id)
                }
            }
            Rule { visible: !!popup.win }
            ActionRow {
                icon: Quickshell.iconPath("window-close")
                visible: !!popup.win
                ink: colors.warning
                label: Language.pick("Close window", "Закрыть окно")
                onClicked: {
                    popup.visible = false
                    popup.closeWindow(popup.win.id)
                }
            }
            Text {
                visible: popup.confirming
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                color: popup.colors.warning
                font.pixelSize: 13
                text: Language.pick("All windows of this process will close. Unsaved changes will be lost.",
                                    "Закроются все окна процесса. Несохранённые изменения пропадут.")
            }
            ActionRow {
                visible: popup.confirming
                ink: colors.warning
                label: Language.pick("End process", "Завершить процесс") + " " + (popup.win?.pid ?? "")
                onClicked: {
                    popup.visible = false
                    popup.forceQuit(popup.win)
                }
            }
            ActionRow {
                visible: Number.isInteger(popup.win?.pid) && popup.win.pid > 1
                icon: Quickshell.iconPath("process-stop")
                ink: colors.warning
                label: popup.confirming ? Language.pick("Cancel", "Отмена")
                                        : Language.pick("Force quit", "Завершить принудительно")
                onClicked: popup.confirming = !popup.confirming
            }
        }
    }
}
