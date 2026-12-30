import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

// Match a Wayland output to the same monitor in ddcutil. Display numbers
// and I2C bus numbers can change, and NVIDIA need not expose a DRM ddc link.
Scope {
    id: monitor
    function external(name) { return /^(DP|HDMI-A|DVI-[DI])-/.test(name) }

    FolderListModel {
        id: drm
        folder: "file:///sys/class/drm"
        showFiles: false
    }
    Instantiator {
        id: ports
        model: drm
        delegate: FileView {
            required property string fileName
            readonly property string connector: fileName.replace(/^card\d+-/, "")
            path: (monitor.external(connector) || /^eDP-\d+$/.test(connector)) ? "/sys/class/drm/" + fileName + "/edid" : ""
            printErrors: false
            property bool ready: !path
            onLoaded: ready = true
            onLoadFailed: ready = true
            readonly property string edid: {
                if (!ready || !path) return ""
                const block = data()
                if (!block || block.byteLength < 128) return ""
                const bytes = new Uint8Array(block)
                let hex = ""
                for (let i = 0; i < 128; ++i) hex += bytes[i].toString(16).padStart(2, "0")
                return hex
            }
        }
    }
    Connections {
        target: Quickshell
        function onScreensChanged() {
            for (let i = 0; i < ports.count; ++i) {
                const port = ports.objectAt(i)
                if (!port?.path) continue
                port.ready = false
                port.reload()
            }
        }
    }

    // Null while reading, empty for an absent or ambiguous monitor. Never
    // let ddcutil pick the first of two displays with identical EDIDs.
    readonly property var displays: {
        if (drm.status === FolderListModel.Loading || ports.count !== drm.count) return null
        const connected = []
        for (let i = 0; i < ports.count; ++i) {
            const port = ports.objectAt(i)
            if (!port?.ready) return null
            if (port.edid) connected.push(port)
        }
        return connected
    }
    function resolve(outputName) {
        const connected = displays
        if (!connected) return null
        const matches = connected.filter(p => p.connector === outputName)
        if (matches.length !== 1) return ""
        const id = matches[0].edid
        return connected.filter(p => p.edid === id).length === 1 ? id : ""
    }
}
