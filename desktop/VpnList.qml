import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: vpn
    required property var colors
    required property bool opened
    signal selected(var command)
    signal closeRequested()
    property var profiles: []
    property string message: ""
    spacing: 10

    // Request only connection metadata. Profile names may contain colons.
    function parse(text) {
        const rows = []
        for (const line of text.split("\n")) {
            const m = /^vpn:([0-9a-fA-F-]{36}):(yes|no):(.*)$/.exec(line)
            if (m) rows.push({uuid: m[1], active: m[2] === "yes", name: m[3]})
        }
        return rows
    }
    onOpenedChanged: {
        if (!opened) return
        profiles = []
        message = Language.pick("Loading…", "Загрузка…")
        scan.running = true
    }
    Process {
        id: scan
        environment: ({LC_ALL: "C"})
        command: ["nmcli", "--terse", "--escape", "no", "--fields", "TYPE,UUID,ACTIVE,NAME", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                vpn.profiles = vpn.parse(text)
                vpn.message = vpn.profiles.length ? "" : Language.pick("No saved VPN profiles.", "Нет сохранённых профилей VPN.")
            }
        }
        onExited: code => { if (code !== 0) vpn.message = Language.pick("Could not load VPN profiles from NetworkManager.", "Не удалось получить список VPN из NetworkManager.") }
    }
    Process {
        id: action
        onExited: code => {
            if (code !== 0)
                Quickshell.execDetached(["notify-send", "VPN", Language.pick(
                    "NetworkManager could not complete the request. Check the connection in the connection editor.",
                    "NetworkManager не выполнил запрос. Проверь подключение в редакторе подключений.")])
            if (vpn.opened) scan.running = true
        }
    }
    Text {
        Layout.fillWidth: true
        visible: text.length > 0
        text: action.running ? Language.pick("Please wait…", "Подожди…") : vpn.message
        color: vpn.colors.muted
        wrapMode: Text.Wrap
        font.pixelSize: 14
    }
    ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 5
        model: vpn.profiles
        ScrollBar.vertical: ScrollBar { palette: vpn.colors.controls }
        delegate: Rectangle {
            id: row
            required property var modelData
            width: list.width - 10
            height: 48
            radius: 8
            color: vpn.colors.raised
            RowLayout {
                anchors.fill: parent
                anchors.margins: 8
                Text {
                    Layout.fillWidth: true
                    text: row.modelData.name
                    textFormat: Text.PlainText
                    color: vpn.colors.ink
                    elide: Text.ElideRight
                }
                Chip {
                    colors: vpn.colors
                    visible: !row.modelData.active
                    enabled: !action.running
                    label: Language.pick("With password…", "С паролем…")
                    // Let nmcli read secrets directly from a terminal, outside Quickshell.
                    onClicked: vpn.selected(["foot", "--hold", "--title=VPN",
                        "nmcli", "--ask", "connection", "up", "uuid", row.modelData.uuid])
                }
                Chip {
                    colors: vpn.colors
                    label: row.modelData.active ? Language.pick("Disconnect", "Отключить") : Language.pick("Connect", "Подключить")
                    ink: row.modelData.active ? colors.good : colors.accent
                    enabled: !action.running
                    onClicked: {
                        action.exec(["nmcli", "connection", row.modelData.active ? "down" : "up",
                            "uuid", row.modelData.uuid])
                        vpn.closeRequested()
                    }
                }
            }
        }
    }
    Chip {
        colors: vpn.colors
        label: Language.pick("Edit connections…", "Настроить подключения…")
        onClicked: vpn.selected(["nm-connection-editor"])
    }
}
