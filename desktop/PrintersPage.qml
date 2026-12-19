pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: page
    required property var colors
    required property string icons
    required property bool opened
    property var printers: []
    property string preferred: ""
    property bool online: false
    spacing: 12

    function refresh() {
        if (opened && !scan.running) scan.running = true
    }
    function parse(output) {
        const rows = []
        const jobs = []
        preferred = ""
        online = /^scheduler is running/m.test(output)
        for (const line of output.split("\n")) {
            const device = /^printer (\S+) (.*)/.exec(line)
            const choice = /^system default destination: (\S+)/.exec(line)
            const job = /^(\S+)-\d+\s+/.exec(line)
            if (device) {
                const state = device[2]
                rows.push({ name: device[1], paused: state.includes("disabled"),
                            printing: state.includes("printing") })
            } else if (choice) preferred = choice[1]
            else if (job) jobs.push(job[1])
        }
        for (const row of rows) row.count = jobs.filter(name => name === row.name).length
        printers = rows
    }
    onOpenedChanged: if (opened) Qt.callLater(refresh)
    Process {
        id: scan
        command: ["env", "LC_ALL=C", "lpstat", "-r", "-p", "-d", "-o"]
        stdout: StdioCollector { onStreamFinished: page.parse(text) }
    }
    Process {
        id: setDefault
        onExited: code => {
            if (code !== 0) Quickshell.execDetached(["notify-send", page.titleText,
                Language.textFor("printersPage", "changeDefaultFailed")])
            page.refresh()
        }
    }
    readonly property string titleText: Language.textFor("printersPage", "title")
    RowLayout {
        Layout.fillWidth: true
        Text {
            Layout.fillWidth: true
            color: page.colors.muted
            text: scan.running ? Language.textFor("printersPage", "checking")
                : page.online ? Language.textFor("printersPage", "available")
                              : Language.textFor("printersPage", "unavailable")
        }
        Chip {
            colors: page.colors
            enabled: !scan.running
            label: Language.textFor("printersPage", "refresh")
            onClicked: page.refresh()
        }
        Chip {
            colors: page.colors
            selected: true
            label: Language.textFor("printersPage", "manage")
            onClicked: Quickshell.execDetached(["system-config-printer"])
        }
    }
    ListView {
        id: list
        Layout.fillHeight: true
        Layout.fillWidth: true
        clip: true
        spacing: 8
        model: page.printers
        ScrollBar.vertical: ScrollBar { palette: page.colors.controls }
        delegate: Rectangle {
            id: row
            required property var modelData
            width: list.width - 10
            height: 74
            radius: 12
            color: page.colors.raised
            RowLayout {
                anchors { fill: parent; margins: 12 }
                spacing: 12
                Image {
                    source: page.icons + "devices/printer.svg"
                    sourceSize: Qt.size(32, 32)
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: row.modelData.name
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.weight: Font.DemiBold
                        color: page.colors.ink
                    }
                    Text {
                        color: row.modelData.paused ? page.colors.warning : page.colors.muted
                        text: (row.modelData.paused ? Language.textFor("printersPage", "paused")
                             : row.modelData.printing ? Language.textFor("printersPage", "printing")
                             : Language.textFor("printersPage", "idle"))
                             + "  ·  " + Language.textFor("printersPage", "jobs").arg(row.modelData.count)
                    }
                }
                Chip {
                    colors: page.colors
                    selected: row.modelData.name === page.preferred
                    label: selected ? Language.textFor("printersPage", "default")
                                    : Language.textFor("printersPage", "setDefault")
                    enabled: !selected && !setDefault.running
                    onClicked: setDefault.exec(["lpoptions", "-d", row.modelData.name])
                }
            }
        }
        Text {
            anchors.centerIn: parent
            width: parent.width - 36
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            color: page.colors.muted
            visible: !scan.running && !list.count
            text: page.online ? Language.textFor("printersPage", "empty")
                              : Language.textFor("printersPage", "offline")
        }
    }
    Chip {
        colors: page.colors
        icon: page.icons + "devices/scanner.svg"
        label: Language.textFor("printersPage", "scan")
        onClicked: Quickshell.execDetached(["naps2"])
    }
}
