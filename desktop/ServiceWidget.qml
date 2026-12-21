import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: state
    required property var modelData
    readonly property string unit: modelData.service
    property bool refreshPending: false
    function refresh() {
        refreshPending = true
        debounce.restart()
    }
    function queryPending() {
        if (!refreshPending || debounce.running || query.running) return
        refreshPending = false
        query.running = true
    }

    // Only unit lifecycle messages trigger a refresh. Never parse translated log text.
    Process {
        running: true
        command: ["journalctl", "--user", "--follow", "--lines=1", "--quiet",
                  "--output=json", "--output-fields=MESSAGE_ID", "USER_UNIT=" + state.unit]
        stdout: SplitParser { onRead: state.refresh() }
    }
    Timer { id: debounce; interval: 80; onTriggered: state.queryPending() }
    Process {
        id: query
        running: true
        command: ["systemctl", "--user", "show", "--property=ActiveState", "--value", state.unit]
        onExited: Qt.callLater(state.queryPending)
        stdout: StdioCollector { onStreamFinished: state.activeState = text.trim() }
    }
    property string activeState: ""
    readonly property bool online: ["active", "reloading", "refreshing"].includes(activeState)
    readonly property bool available: online || ["inactive", "failed"].includes(activeState)
    readonly property bool starting: activeState === "activating"
    readonly property bool stopping: activeState === "deactivating"

    function message(key) { return Language.resolve(modelData.translations, key) }
    readonly property string title: message("title") || unit
    readonly property string status: change.running || starting || stopping ? "…"
        : !available ? "?" : message(online ? "on" : "off")
    readonly property string label: modelData.icon ? modelData.icon + "  " + status : title + " " + status
    readonly property string hint: title + " · " + message(online ? "stop" : "start")

    function toggle() {
        if (!available || change.running) return
        const action = online ? "stop" : "start"
        change.exec(modelData.command.length ? modelData.command.concat([action])
                    : ["systemctl", "--user", "--no-ask-password", action, unit])
    }
    Process {
        id: change
        onExited: (code, exitStatus) => {
            state.refresh()
            if (code === 0 && exitStatus === 0) return
            const key = state.modelData.errors[String(code)] || "failed"
            Quickshell.execDetached(["notify-send", "--", state.title, state.message(key) || state.message("failed")])
        }
    }
}
