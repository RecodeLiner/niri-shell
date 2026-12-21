pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Io

Item {
    id: panel
    required property var root
    property bool lockMode: false
    property alias field: input
    property string confirm: ""
    Connections {
        target: panel.root
        function onClearFields() { input.clear() }
    }
    FileView {
        id: modeFile
        path: "/var/lib/niri-greeter/theme"
        printErrors: false
        watchChanges: panel.lockMode
        onFileChanged: reload()
    }
    Theme {
        id: colors
        accentSource: panel.root.accent.toString()
        mode: ["light", "dark"].includes(modeFile.text().trim()) ? modeFile.text().trim() : "auto"
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Process {
        id: power
        onExited: (code, state) => {
            if (code !== 0) root.status = Language.textFor("auth", "powerFailed")
        }
    }
    Timer { id: dismiss; interval: 4500; onTriggered: panel.confirm = "" }

    // A static dusk landscape, drawn once at the panel's native size.
    Canvas {
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const c = getContext("2d")
            const w = width, h = height
            const sky = c.createLinearGradient(0, 0, 0, h)
            sky.addColorStop(0, "#0b1020")
            sky.addColorStop(0.52, Qt.tint("#182038", Qt.alpha(root.accent, 0.21)).toString())
            sky.addColorStop(0.82, root.accent.toString())
            sky.addColorStop(1, "#101622")
            c.fillStyle = sky
            c.fillRect(0, 0, w, h)
            for (let i = 1; i < 165; ++i) {
                const x = (i * 0.618034 % 1), y = (i * i * 0.1371 % 1)
                if (Math.abs(x - 0.5) < 0.16) continue
                c.fillStyle = Qt.rgba(1, 1, 1, 0.12 + (i % 6) / 16).toString()
                c.fillRect(x*w, y*h*0.6, 1 + i%2, 1 + i%2)
            }
            const shades = ["#586283", "#37405f", "#232c46", "#161c30", "#0c1120"]
            for (let k = 0; k < shades.length; ++k) {
                c.beginPath()
                c.moveTo(0,h)
                for (let i = 0; i <= 240; ++i) {
                    const t = i/240
                    const wave = 0.045*Math.sin(11*t+3*k) + 0.018*Math.cos(23*t+k)
                               + 0.008*Math.sin(50*t+k) + 0.003*Math.cos(141*t)
                    c.lineTo(t*w,h*(0.74 + k*0.05 - (0.44-k*0.05)*Math.abs(t-0.5) + wave))
                }
                c.lineTo(w,h)
                c.closePath()
                c.fillStyle = Qt.tint(shades[k], Qt.alpha(root.accent, (4-k)*0.065)).toString()
                c.fill()
            }
        }
    }

    component LabelText: Text {
        font.family: "Open Sans"
        font.pixelSize: 15
        color: "#f4f5ff"
        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignHCenter
    }
    Row {
        anchors { top: parent.top; right: parent.right; margins: 32 }
        spacing: 18
        LabelText { text: Language.textFor("auth", "caps"); visible: root.caps; color: "#ffd29d" }
        LabelText { text: root.layout; visible: !!root.layout; font.bold: true }
    }

    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -parent.height * 0.055
        spacing: 6
        LabelText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            font.pixelSize: Math.min(100, panel.height * 0.13)
            font.weight: Font.Light
        }
        LabelText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.date.toLocaleDateString(Language.dateLocale, "dddd, d MMMM")
            font.pixelSize: 19
            color: "#dce1f9"
        }
        Item { width: 1; height: Math.min(56, panel.height * 0.055) }
        LabelText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.username
            font.pixelSize: 22
            font.weight: Font.DemiBold
        }
        Item { width: 1; height: 6 }
        Rectangle {
            width: Math.min(360, panel.width - 44)
            height: 58
            radius: 29
            color: Qt.alpha(colors.surface, 0.94)
            border.color: input.activeFocus ? colors.accent : colors.muted
            border.width: input.activeFocus ? 2 : 1
            TextInput {
                id: input
                anchors { left: parent.left; right: submitButton.left; verticalCenter: parent.verticalCenter
                          leftMargin: 22; rightMargin: 12 }
                focus: true
                readOnly: !root.waiting
                clip: true
                color: colors.ink
                font.pixelSize: 18
                echoMode: root.secret ? TextInput.Password : TextInput.Normal
                passwordMaskDelay: 0
                inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhSensitiveData
                onAccepted: root.submit(input.text)
                onActiveFocusChanged: if (activeFocus) panel.root.refreshCaps()
                function refreshCapsForKey(event, released) {
                    if (event.isAutoRepeat) return
                    if (event.key === Qt.Key_CapsLock || event.key === Qt.Key_Mode_switch
                            || (released && event.key === Qt.Key_Shift))
                        panel.root.refreshCaps()
                }
                Keys.onReleased: event => input.refreshCapsForKey(event, true)
                Keys.onPressed: event => {
                    input.refreshCapsForKey(event, false)
                    if (event.key === Qt.Key_Escape) {
                        clear()
                        panel.confirm = ""
                    }
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        event.accepted = true
                        if (!event.isAutoRepeat) root.submit(input.text)
                    }
                }
            }
            LabelText {
                anchors.fill: input
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignVCenter
                text: panel.lockMode && !root.waiting
                      ? (root.authActive ? Language.textFor("auth", "touch") : "")
                      : root.prompt
                elide: Text.ElideRight
                visible: !input.text
                color: colors.muted
            }
            Button {
                id: submitButton
                anchors { right: parent.right; rightMargin: 7; verticalCenter: parent.verticalCenter }
                width: 44; height: 44
                Accessible.name: Language.textFor("auth", "signIn")
                onClicked: {
                    input.forceActiveFocus()
                    root.submit(input.text)
                }
                background: Rectangle {
                    radius: 22
                    color: submitButton.hovered || submitButton.visualFocus ? colors.ink : colors.accent
                }
                contentItem: LabelText { text: "→"; font.pixelSize: 26; color: colors.surface; verticalAlignment: Text.AlignVCenter }
            }
        }
        LabelText {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width
            height: 52
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            text: root.live ? root.status : Language.textFor("auth", "preview")
            style: Text.Outline
            styleColor: "#70101928"
        }
    }

    Row {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 38 }
        spacing: 10
        Repeater {
            model: ["suspend", "reboot", "poweroff"]
            Button {
                id: action
                required property string modelData
                required property int index
                readonly property bool asking: panel.confirm === modelData
                text: Language.textFor(asking ? "confirmPower" : "powerActions", ["sleep", "restart", "shutdown"][index])
                width: Math.min(152, (panel.width-40)/3)
                height: 44
                enabled: root.live && !power.running
                background: Rectangle {
                    radius: 22
                    color: action.asking ? colors.accent : action.hovered ? colors.raised : Qt.alpha(colors.surface, 0.93)
                    border.color: action.visualFocus ? colors.ink : colors.raised
                }
                contentItem: LabelText {
                    text: action.text
                    color: action.asking ? colors.surface : colors.ink
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: 14
                }
                onClicked: {
                    input.clear()
                    if (asking) {
                        power.exec([Quickshell.env("LOGIN_POWER"), "--no-ask-password", modelData])
                        panel.confirm = ""
                    } else {
                        panel.confirm = modelData
                        dismiss.restart()
                    }
                    input.forceActiveFocus()
                }
            }
        }
    }
    LabelText {
        anchors { bottom: parent.bottom; left: parent.left; margins: 18 }
        font.pixelSize: 12
        color: "#b0bad3"
        text: "F2  ·  " + Language.textFor("auth", "console")
        visible: !panel.lockMode && panel.width > 760
    }
}
