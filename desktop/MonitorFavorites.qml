import QtQuick
import Quickshell.Io

Favorites {
    id: favorites
    required property string outputName
    required property var edid
    readonly property string connectorFile: "favorites-" + encodeURIComponent(outputName) + ".json"

    // A monitor can move between connectors. For missing or duplicate EDIDs,
    // keep the connector-specific list rather than sharing it across outputs.
    fileName: edid ? "favorites-edid-" + Qt.md5(edid) + ".json" : connectorFile
    readonly property Favorites legacy: Favorites { fileName: favorites.connectorFile }

    readonly property FileView migrated: FileView {
        path: favorites.legacy.path + ".migrated"
        blockLoading: true
        blockWrites: true
        printErrors: false
    }

    // Seed a new monitor profile once. Leave the old list intact for rollback.
    property string migrationTarget: ""
    onSaved: {
        if (path === migrationTarget) migrated.setText(fileName + "\n")
        migrationTarget = ""
    }
    onLoadFailed: error => {
        if (error !== FileViewError.FileNotFound || !edid) return
        const target = path
        Qt.callLater(() => {
            if (path === target && !loaded && !migrated.text() && legacy.text() && legacy.ids) {
                migrationTarget = target
                saveIds(legacy.ids)
            }
        })
    }
}
