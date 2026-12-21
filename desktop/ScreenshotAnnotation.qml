import QtQuick
import QtCore
import Quickshell
import Quickshell.Io

Scope {
    id: capture
    readonly property string directory: Quickshell.env("XDG_RUNTIME_DIR") + "/niri-annotate/"
    readonly property string editor: Quickshell.env("NIRI_SATTY") || ""
    readonly property string pictures: decodeURIComponent(
        StandardPaths.writableLocation(StandardPaths.PicturesLocation).toString().slice("file://".length))
    readonly property string output: pictures + "/Screenshots"

    IpcHandler {
        target: "screenshot"
        function annotate(): void {
            if (!capture.editor || prepare.running) return
            prepare.running = true
        }
    }
    Process {
        id: prepare
        command: ["mkdir", "-p", "--", capture.output]
        onExited: code => {
            if (code !== 0) return
            // Cancelled selections produce no file or event. Never reuse their paths.
            const path = capture.directory + Date.now() + ".png"
            Quickshell.execDetached(["niri", "msg", "action", "screenshot",
                                     "--show-pointer", "false", "--path", path])
        }
    }
    function captured(path) {
        if (!editor || !path.startsWith(directory) || !/^\d+\.png$/.test(path.slice(directory.length))) return
        editorJob.createObject(capture, { input: path })
    }

    // One descriptor per capture. Type=exec waits until Satty has opened stdin.
    Component {
        id: editorJob
        Process {
            required property string input
            command: ["systemd-run", "--user", "--collect", "--quiet", "--service-type=exec",
                      "--expand-environment=no", "--property=StandardInput=file:" + input,
                      "--", capture.editor, "--filename", "-", "--copy-command", "wl-copy",
                      "--output-filename", capture.output + "/Screenshot-%Y-%m-%d_%H-%M-%S.png"]
            Component.onCompleted: running = true
            onExited: code => {
                if (code !== 0) console.warn("Could not start Satty", code)
                Quickshell.execDetached(["rm", "-f", "--", input])
                destroy()
            }
        }
    }
}
