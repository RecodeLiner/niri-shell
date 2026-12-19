import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

Scope {
    id: indicator
    readonly property bool active: {
        for (let i = 0; i < readers.count; ++i)
            if (readers.objectAt(i)?.lit) return true
        return false
    }

    // Caps can change without a layout event (Shift+Caps or another keyboard).
    FolderListModel {
        id: leds
        folder: "file:///sys/class/leds"
        showFiles: false
    }
    Instantiator {
        id: readers
        model: leds
        delegate: FileView {
            required property string fileName
            path: fileName.endsWith("::capslock") ? "/sys/class/leds/" + fileName + "/brightness" : ""
            printErrors: false
            readonly property bool lit: !!path && text().trim() === "1"
        }
    }
    Timer {
        interval: 400
        running: true
        repeat: true
        onTriggered: {
            for (let i = 0; i < readers.count; ++i) {
                const led = readers.objectAt(i)
                if (led?.path) led.reload()
            }
        }
    }
}
