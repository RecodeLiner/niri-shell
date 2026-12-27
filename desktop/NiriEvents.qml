import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: stream
    property string executable: "niri"
    signal eventReceived(var event)
    signal layoutReceived(int index)

    Process {
        id: events
        command: [stream.executable, "msg", "--json", "event-stream"]
        running: !!Quickshell.env("NIRI_SOCKET")
        stdout: SplitParser {
            onRead: line => {
                if (!line.trim()) return
                let event
                try {
                    event = JSON.parse(line)
                } catch (error) {
                    console.warn("Ignoring malformed niri event")
                    return
                }
                if (!event || typeof event !== "object" || Array.isArray(event)) return
                reconnect.interval = 1500
                const index = event.KeyboardLayoutSwitched?.idx
                    ?? event.KeyboardLayoutsChanged?.keyboard_layouts?.current_idx
                // A fresh snapshot also refreshes Caps Lock when the layout is unchanged.
                if (Number.isInteger(index)) stream.layoutReceived(index)
                stream.eventReceived(event)
            }
        }
        onExited: reconnect.restart()
    }

    // Retry only when the stream closes. Back off if niri is still unavailable.
    Timer {
        id: reconnect
        interval: 1500
        onTriggered: {
            interval = Math.min(30000, interval * 2)
            events.running = true
        }
    }
}
