pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam

AuthRoot {
    id: controller
    readonly property string username: Quickshell.env("USER")
    readonly property bool live: lock.secure
    readonly property bool authActive: pam.active
    // A key can enumerate after resume, while PAM is already asking for a password.
    Process {
        running: true
        command: [Quickshell.env("LOCK_UDEV"), "monitor", "--udev", "--property", "--subsystem-match=usb"]
        stdout: SplitParser {
            onRead: data => {
                if (/^PRODUCT=349e\/0?204\//i.test(data)) usbChange.restart()
            }
        }
    }
    // A single USB device generates multiple events. Wait until its HID node settles.
    Timer {
        id: usbChange
        interval: 450
        // Discard a stale password prompt without starting another token request.
        onTriggered: if (controller.waiting) controller.cancelAttempt()
    }
    function begin() {
        if (!lock.secure || pam.active) return
        status = ""
        waiting = false
        clearFields()
        if (!pam.start()) failed()
    }
    function cancelAttempt() {
        if (pam.active) pam.abort()
        failed()
    }
    function failed() {
        if (!lock.secure) return
        waiting = false
        clearFields()
        status = Language.textFor("auth", "retry")
    }
    function submit(value) {
        if (!lock.secure) return
        if (!waiting) {
            begin()
            return
        }
        if (!pam.responseRequired) return
        waiting = false
        clearFields()
        pam.respond(value)
    }
    // A USB operation can span suspend. Never time out a password being typed.
    Timer {
        interval: 25000
        running: lock.secure && pam.active && !controller.waiting
        onTriggered: controller.cancelAttempt()
    }
    Process { id: ready; command: [Quickshell.env("LOCK_NOTIFY"), "--ready"] }
    PamContext {
        id: pam
        config: "niri-lock"
        user: controller.username
        onPamMessage: {
            controller.waiting = responseRequired
            controller.status = responseRequired ? "" : message
        }
        onCompleted: result => {
            if (result === PamResult.Success && lock.secure) {
                usbChange.stop()
                lock.locked = false
                Qt.callLater(Qt.quit)
            } else controller.failed()
        }
        onError: controller.failed()
    }
    WlSessionLock {
        id: lock
        locked: true
        onSecureStateChanged: if (secure) {
            ready.running = true
            // The live binding may still be stale inside the secure signal.
            Qt.callLater(controller.begin)
        }
        WlSessionLockSurface {
            color: "#101421"
            AuthPanel {
                anchors.fill: parent
                root: controller
                lockMode: true
            }
        }
    }
}
