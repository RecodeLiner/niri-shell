import Quickshell
import Quickshell.Io

// SystemClock's timer pauses during suspend. The host can touch a file
// on resume or a wall-clock change to refresh it without polling.
SystemClock {
    id: clock

    readonly property FileView clockChange: FileView {
        path: Quickshell.env("NIRI_CLOCK_CHANGE_FILE") || ""
        watchChanges: path !== ""
        onFileChanged: {
            if (!clock.enabled) return
            clock.enabled = false
            clock.enabled = true
        }
    }
}
