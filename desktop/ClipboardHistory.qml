import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: clips
    required property var colors
    required property bool opened
    signal closeRequested()
    readonly property var base: ["cliphist", "-db-path", Quickshell.env("XDG_RUNTIME_DIR") + "/niri-clipboard/db"]
    property var entries: []
    function entryTitle(entry) {
        return entry.image ? Language.textFor("clipboardHistory", "image").arg(entry.image)
                           : entry.content || Language.textFor("clipboardHistory", "whitespace")
    }
    property bool confirmClear: false
    property bool failed: false
    spacing: 10

    function focusSearch() { search.forceActiveFocus() }
    function selectEntry(entry) {
        if (!entry || action.running) return
        action.command = ["niri-clipboard-copy", entry.key]
        action.running = true
    }
    function removeEntry(entry) {
        if (!entry || action.running) return
        action.command = base.concat("delete")
        action.stdinEnabled = true
        action.running = true
        action.write(entry.key + "\n")
        action.stdinEnabled = false
    }
    onOpenedChanged: {
        search.clear()
        confirmClear = false
        failed = false
        entries = []
        if (opened) scan.running = true
    }
    Process {
        id: scan
        command: clips.base.concat(["-preview-width", "512", "list"])
        stdout: StdioCollector {
            onStreamFinished: {
                if (!clips.opened) return
                const rows = []
                for (const line of text.split("\n")) {
                    const m = /^(\d+)\t(.*)$/.exec(line)
                    if (!m) continue
                    const image = /^\[\[ binary data (.+) \]\]$/.exec(m[2])
                    rows.push({key: m[1], image: image?.[1], content: m[2]})
                }
                clips.entries = rows
            }
        }
    }
    Process {
        id: action
        onExited: code => {
            if (!clips.opened) return
            clips.confirmClear = false
            clips.failed = code !== 0
            if (clips.failed) return
            if (command[0] === "niri-clipboard-copy") clips.closeRequested()
            else scan.running = true
        }
    }
    TextField {
        palette: clips.colors.controls
        id: search
        Layout.fillWidth: true
        Layout.preferredHeight: 42
        color: clips.colors.ink
        placeholderText: Language.textFor("clipboardHistory", "search")
        placeholderTextColor: clips.colors.muted
        font.pixelSize: 15
        leftPadding: 14
        background: Rectangle { radius: 9; color: clips.colors.raised }
        Keys.onDownPressed: list.incrementCurrentIndex()
        Keys.onUpPressed: list.decrementCurrentIndex()
        Keys.onEscapePressed: clips.closeRequested()
        onAccepted: clips.selectEntry(list.model[list.currentIndex])
    }
    ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 5
        model: clips.entries.filter(e => clips.entryTitle(e).toLowerCase().includes(search.text.toLowerCase()))
        onModelChanged: { currentIndex = count ? 0 : -1; positionViewAtBeginning() }
        ScrollBar.vertical: ScrollBar { palette: clips.colors.controls }
        delegate: Rectangle {
            id: row
            required property var modelData
            width: list.width - 10
            height: 54
            radius: 9
            color: ListView.isCurrentItem ? Qt.tint(clips.colors.raised, Qt.alpha(clips.colors.accent, 0.18))
                : hit.containsMouse ? clips.colors.raised : "transparent"
            Text {
                anchors { left: parent.left; right: remove.left; verticalCenter: parent.verticalCenter; margins: 10 }
                text: clips.entryTitle(row.modelData)
                textFormat: Text.PlainText
                color: clips.colors.ink
                font.pixelSize: 14
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            MouseArea {
                id: hit
                anchors { left: parent.left; right: remove.left; top: parent.top; bottom: parent.bottom }
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: clips.selectEntry(row.modelData)
            }
            Chip {
                id: remove
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                colors: clips.colors
                label: "✕"
                Accessible.name: Language.textFor("clipboardHistory", "remove")
                onClicked: clips.removeEntry(row.modelData)
            }
        }
        Text {
            anchors.centerIn: parent
            visible: !list.count && !scan.running
            color: clips.colors.muted
            text: search.text ? Language.textFor("clipboardHistory", "emptySearch")
                              : Language.textFor("clipboardHistory", "empty")
        }
    }
    RowLayout {
        Layout.fillWidth: true
        Text {
            Layout.fillWidth: true
            color: clips.failed ? clips.colors.warning : clips.colors.muted
            text: clips.failed ? Language.textFor("clipboardHistory", "actionFailed")
                               : Language.textFor("clipboardHistory", "copyHint")
            wrapMode: Text.Wrap
        }
        Chip {
            visible: clips.entries.length > 0
            colors: clips.colors
            ink: clips.confirmClear ? colors.warning : colors.ink
            label: clips.confirmClear ? Language.textFor("clipboardHistory", "confirmClear") : Language.textFor("clipboardHistory", "clearAll")
            onClicked: {
                if (!clips.confirmClear) { clips.confirmClear = true; return }
                if (action.running) return
                action.command = clips.base.concat("wipe")
                action.running = true
            }
        }
    }
}
