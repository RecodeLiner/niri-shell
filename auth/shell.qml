pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Services.Greetd

AuthRoot {
    id: controller
    readonly property string username: Quickshell.env("LOGIN_USER") || Quickshell.env("USER")
    readonly property string session: Quickshell.env("LOGIN_SESSION") || ""
    readonly property bool live: Greetd.available && session.length > 0
    function begin() {
        if (live && Greetd.state === GreetdState.Inactive)
            Greetd.createSession(username)
    }
    function submit(value) {
        if (!live || form.confirm || retry.running) return
        if (!waiting) {
            begin()
            return
        }
        waiting = false
        status = ""
        Greetd.respond(value)
        clearFields()
    }
    function reset(message) {
        clearFields()
        waiting = false
        secret = true
        status = message
    }
    Component.onCompleted: Qt.callLater(begin)

    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (!responseRequired) {
                controller.status = message
                return
            }
            controller.secret = !echoResponse
            controller.prompt = message.trim().replace(/:$/, "") || Language.textFor("auth", "password")
            controller.waiting = true
            form.field.forceActiveFocus()
        }
        function onAuthFailure(message) {
            controller.reset(message || Language.textFor("auth", "authFailed"))
            retry.restart()
        }
        function onError(error) {
            controller.reset(error || Language.textFor("auth", "signInFailed"))
        }
        function onReadyToLaunch() {
            controller.reset(Language.textFor("auth", "starting"))
            Greetd.launch([controller.session], ["XDG_SESSION_TYPE=wayland",
                "XDG_CURRENT_DESKTOP=niri", "XDG_SESSION_DESKTOP=niri"])
        }
    }
    Timer { id: retry; interval: 450; onTriggered: controller.begin() }

    Window {
        id: panel
        visibility: Window.FullScreen
        flags: Qt.FramelessWindowHint | Qt.Window
        color: "#101421"

        AuthPanel {
            id: form
            anchors.fill: parent
            root: controller
        }
    }
}
