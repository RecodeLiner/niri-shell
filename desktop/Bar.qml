import QtQuick
import Quickshell.Wayland
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

PanelWindow {
    id: bar
    signal firstFrame()
    Connections {
        target: bar.contentItem.Window.window
        function onFrameSwapped() {
            enabled = false
            bar.firstFrame()
        }
    }
    required property var ui
    required property var colors
    required property var wm
    required property var streaming
    required property date time
    required property int count
    readonly property var spaces: wm.spaces.filter(s => s.output === screen.name).sort((a,b) => a.idx - b.idx)
    readonly property var current: spaces.find(s => s.is_active)
    readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
    readonly property var battery: UPower.displayDevice
    anchors { left: true; right: true; bottom: true }
    implicitHeight: 38
    exclusiveZone: 38
    color: "transparent"
    Rectangle {
        anchors.fill: parent
        color: bar.colors.surfaceBackground
        topLeftRadius: bar.colors.panelRadius
        topRightRadius: bar.colors.panelRadius
    }
    IdleInhibitor {
        window: bar
        enabled: bar.ui.keepAwake
    }
    // Keep the same layer focus policy while the pointer moves into the popup.
    WlrLayershell.keyboardFocus: (taskHover.hovered || tasks.pressedTask || taskMenu.visible)
        ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // A Wayland popup can stay open when the parent panel receives a click.
    // Observe the press without taking it away from the button under the pointer.
    MouseArea {
        anchors.fill: parent
        z: 1
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onPressed: mouse => {
            mouse.accepted = false
            bar.ui.panelPressed()
        }
        onWheel: wheel => wheel.accepted = false
    }
    Connections {
        target: bar.ui
        function onPanelPressed() { taskMenu.visible = false }
    }
    TaskMenu {
        id: taskMenu
        panel: bar
        colors: bar.colors
        pins: bar.ui.pins
        onForceQuit: win => {
            // The menu can outlive its target.
            if (Number.isInteger(win.pid) && win.pid > 1 &&
                    bar.wm.windows.some(w => w.id === win.id && w.pid === win.pid))
                Quickshell.execDetached(["kill", "-KILL", "--", String(win.pid)])
        }
        onCloseWindow: windowId => bar.wm.action("close-window", "--id", String(windowId))
        onFocusWindow: windowId => bar.wm.action("focus-window", "--id", String(windowId))
        onNewWindow: app => bar.ui.newWindow(app)
    }
    // Keep hints off the panel surface and out of the compositor's input region.
    property Item hintTarget: null
    function hover(item, active) {
        if (active && item.hint) {
            hintTarget = item
            delay.restart()
        } else if (hintTarget === item) {
            hintTarget = null
            delay.stop()
        }
    }
    component BarChip: Chip {
        property string hint: ""
        onHoveredChanged: bar.hover(this, hovered)
    }
    Timer { id: delay; interval: 500 }
    PanelWindow {
        screen: bar.screen
        id: hintWindow
        visible: !!bar.hintTarget && !delay.running && !taskMenu.visible && !bar.ui.menu && caption.text.length > 0
        mask: Region {}
        anchors { left: true; bottom: true }
        margins.bottom: bar.implicitHeight + 6
        margins.left: {
            const item = bar.hintTarget
            if (!item) return 0
            const center = item.mapToItem(bar.contentItem, item.width / 2, 0).x
            return Math.max(6, Math.min(bar.width - implicitWidth - 6, Math.round(center - implicitWidth / 2)))
        }
        implicitWidth: Math.min(420, caption.implicitWidth + 24)
        implicitHeight: 34
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        Rectangle {
            anchors.fill: parent
            color: bar.colors.surface
            border.color: bar.colors.raised
            radius: 10
            Text {
                id: caption
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 22
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: bar.hintTarget?.hint ?? ""
                color: bar.colors.ink
                font.pixelSize: 13
            }
        }
    }

    component Divider: Rectangle {
        implicitWidth: 1
        implicitHeight: 18
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        color: Qt.alpha(bar.colors.muted, 0.34)
    }
    Rectangle {
        x: bar.colors.panelRadius
        width: parent.width - 2 * x
        height: 1
        color: Qt.alpha(bar.colors.muted, 0.26)
    }
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 3
        BarChip {
            colors: bar.colors
            label: Language.pick("☰   Apps", "☰   Приложения")
            ink: colors.accent
            hint: Language.pick("Win + Space · Right-click for overview", "Win + Space · ПКМ - обзор окон")
            onClicked: bar.ui.toggle("apps", bar.screen.name)
            onRightClicked: bar.wm.action("toggle-overview")
        }
        Repeater {
            model: bar.spaces
            delegate: BarChip {
                required property var modelData
                colors: bar.colors
                label: String(modelData.idx)
                selected: modelData.is_active
                onClicked: bar.wm.select(modelData)
            }
        }
        Divider {}
        BarChip {
            colors: bar.colors
            icon: Quickshell.iconPath("window-pin", "folder")
            iconSize: 22
            iconTint: colors.accent
            color: hovered ? colors.raised : Qt.alpha(colors.accent, 0.10)
            hint: Language.pick("Shortcuts", "Ярлыки")
            Accessible.name: hint
            onClicked: bar.ui.toggle("shortcuts", bar.screen.name)
        }
        Divider {}
        Flickable {
            id: strip
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredHeight: 28
            clip: true
            contentWidth: tasks.implicitWidth
            contentHeight: 28
            boundsBehavior: Flickable.StopAtBounds
            TaskModel {
                id: taskModel
                allWindows: bar.wm.windows
                workspaceId: bar.current?.id
            }
            function scrollBy(delta) {
                contentX = Math.max(0, Math.min(Math.max(0, contentWidth - width), contentX - delta))
            }
            onContentWidthChanged: scrollBy(0)
            onWidthChanged: scrollBy(0)
            Row {
                id: tasks
                HoverHandler { id: taskHover }
                // Reuse buttons on focus changes. Freeze their targets until the click finishes.
                property Item pressedTask: null
                property var entries: []
                property int dragIndex: -1
                property real pointerX: 0
                readonly property int destination: {
                    if (dragIndex < 0) return -1
                    const i = Math.floor((strip.contentX + pointerX) / (buttonWidth + spacing))
                    return Math.max(0, Math.min(i, entries.length - 1))
                }
                readonly property int buttonWidth: 34
                Timer {
                    running: tasks.dragIndex >= 0 && (tasks.pointerX < 20 || tasks.pointerX > strip.width - 20)
                    repeat: true
                    interval: 35
                    onTriggered: strip.scrollBy(tasks.pointerX < 20 ? 10 : -10)
                }
                function finishDrag(inside) {
                    const from = dragIndex, to = destination
                    dragIndex = -1
                    if (!inside || from < 0 || from === to || pointerX < 0 || pointerX > strip.width) return
                    taskModel.moveWindow(entries[from].win.id, entries[to].win.id)
                }
                Binding on entries {
                    when: !tasks.pressedTask
                    value: taskModel.items
                    restoreMode: Binding.RestoreNone
                }
                function resumeUpdates() {
                    if (!pressedTask?.pressed) pressedTask = null
                }
                spacing: 3
                Repeater {
                    model: tasks.entries.length
                    delegate: Chip {
                        id: task
                        required property int index
                        readonly property var modelData: tasks.entries[index] ?? {}
                        readonly property var app: modelData.app
                        readonly property var win: modelData.win
                        colors: bar.colors
                        icon: Quickshell.iconPath(app?.icon || "application-x-executable", "application-x-executable")
                        width: tasks.buttonWidth
                        height: 28
                        draggable: true
                        onDragging: x => {
                            tasks.pointerX = mapToItem(strip, x, 0).x
                            tasks.dragIndex = index
                        }
                        onDropped: inside => tasks.finishDrag(inside)
                        opacity: tasks.dragIndex === index ? 0.5 : 1
                        border.width: tasks.destination === index ? 2 : 0
                        border.color: colors.accent
                        Accessible.role: Accessible.Button
                        readonly property string hint: win?.title || app?.name || win?.app_id || ""
                        Accessible.name: hint
                        onHoveredChanged: bar.hover(task, hovered)
                        readonly property var windowId: win?.id
                        onWindowIdChanged: if (hovered) bar.hover(task, true)
                        color: pressed ? Qt.alpha(colors.accent, 0.25)
                            : hovered ? colors.raised
                            : win?.is_focused ? Qt.alpha(colors.accent, 0.14) : "transparent"
                        onPressedChanged: {
                            if (pressed) tasks.pressedTask = task
                            else Qt.callLater(tasks.resumeUpdates)
                        }
                        onClicked: modifiers => {
                            if (app && (modifiers & Qt.ShiftModifier)) bar.ui.newWindow(app)
                            else if (win) bar.wm.action("focus-window", "--id", String(win.id))
                        }
                        onRightClicked: taskMenu.openFor(task, app, win)
                        onScrolled: delta => strip.scrollBy(delta)
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            visible: !!task.win
                            width: task.win?.is_focused ? 18 : 6
                            height: 3
                            radius: 2
                            color: task.win?.is_focused ? bar.colors.accent : bar.colors.muted
                        }
                    }
                }
            }
        }
        Divider {}
        BarChip {
            colors: bar.colors
            visible: !!bar.streaming
            label: "🎮  " + (bar.streaming?.label ?? "")
            ink: bar.streaming?.online ? colors.good : colors.muted
            hint: "Sunshine · " + (bar.streaming?.online ? Language.pick("Stop", "Остановить") : Language.pick("Start", "Запустить"))
            onClicked: bar.streaming.toggle()
        }
        BarChip {
            colors: bar.colors
            label: "VPN"
            hint: Language.pick("VPN profiles · Right-click for network settings", "Профили VPN · ПКМ - настройки сети")
            ink: colors.accent
            onClicked: bar.ui.toggle("vpn", bar.screen.name)
            onRightClicked: Quickshell.execDetached(["nm-connection-editor"])
        }
        Repeater {
            model: SystemTray.items
            delegate: Rectangle {
                id: tray
                required property var modelData
                implicitWidth: 27
                implicitHeight: 28
                color: bar.colors.traySurface
                border.width: pointer.containsMouse ? 2 : 0
                border.color: bar.colors.accent
                radius: 6
                Image {
                    anchors.centerIn: parent
                    source: tray.modelData.icon
                    width: 16
                    height: 16
                    fillMode: Image.PreserveAspectFit
                    sourceSize.width: width * Screen.devicePixelRatio
                    sourceSize.height: height * Screen.devicePixelRatio
                }
                MouseArea {
                    id: pointer
                    anchors.fill: parent
                    hoverEnabled: true
                    onContainsMouseChanged: bar.hover(tray, containsMouse)
                    onPressed: bar.hover(tray, false)
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: mouse => {
                        const item = tray.modelData
                        if (mouse.button === Qt.MiddleButton) item.secondaryActivate()
                        else if (item.hasMenu && (item.onlyMenu || mouse.button === Qt.RightButton || /nm-applet|networkmanager/i.test(item.id))) {
                            const pos = tray.mapToItem(bar.contentItem, 0, 0)
                            item.display(bar, Math.round(pos.x), Math.round(pos.y))
                        } else item.activate()
                    }
                    onWheel: e => tray.modelData.scroll(e.angleDelta.y, false)
                }
                readonly property string hint: modelData.tooltipTitle || modelData.title || ""
            }
        }
        BarChip {
            colors: bar.colors
            label: bar.wm.language === 1 ? "RU" : "US"
            ink: colors.accent
            hint: bar.wm.caps.active ? Language.pick("Caps Lock is on", "Caps Lock включён") : ""
            Rectangle {
                visible: bar.wm.caps.active
                anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 2 }
                width: parent.width - 14
                height: 2
                radius: 1
                color: bar.colors.accent
            }
            onClicked: bar.wm.action("switch-layout", "next")
        }
        Divider {}
        BarChip {
            colors: bar.colors
            label: bar.time.toLocaleString(Qt.locale(Language.pick("en_GB", "ru_RU")), "ddd, d MMM   HH:mm:ss") + (bar.ui.doNotDisturb ? "  ·  ☾" : "") + (bar.count ? "  • " + bar.count : "")
            hint: Language.pick("Calendar · Right-click for notifications", "Календарь · ПКМ — уведомления")
            onClicked: bar.ui.toggle("calendar", bar.screen.name)
            onRightClicked: bar.ui.toggle("inbox", bar.screen.name)
        }
        Rectangle {
            id: controls
            readonly property bool expanded: bar.ui.menu === "session" && bar.ui.target === bar.screen.name
            readonly property string title: Language.pick("Controls", "Управление")
            readonly property string hint: overBattery
                ? (bar.ui.keepAwake ? Language.pick("Keep awake: on", "Не засыпать - вкл.") : Language.pick("Keep awake: off", "Не засыпать - выкл."))
                    + Language.pick(" · Middle-click to toggle", " · СКМ для переключения")
                : Language.pick("Control Center · Scroll for volume", "Центр управления · Колесо - громкость")
            readonly property bool overBattery: batteryIcon.visible && controlHit.mouseX >= status.x + batteryIcon.x
                && controlHit.mouseX < status.x + split.x
            implicitWidth: status.implicitWidth + 20
            implicitHeight: 30
            Layout.leftMargin: 4
            radius: 15
            color: expanded || controlHit.containsMouse
                ? Qt.tint(bar.colors.raised, Qt.alpha(bar.colors.accent, 0.18)) : bar.colors.raised
            border.color: Qt.alpha(bar.colors.accent, expanded || controlHit.containsMouse ? 0.7 : 0.32)
            Accessible.role: Accessible.Button
            Accessible.name: hint
            Accessible.onPressAction: bar.ui.toggle("session", bar.screen.name)

            component StatusIcon: Image {
                width: 16
                height: 16
                sourceSize.width: width * Screen.devicePixelRatio
                sourceSize.height: height * Screen.devicePixelRatio
                fillMode: Image.PreserveAspectFit
                anchors.verticalCenter: parent.verticalCenter
            }
            component StatusText: Text {
                anchors.verticalCenter: parent.verticalCenter
                font.pixelSize: 13
                font.weight: Font.Medium
                color: bar.colors.ink
            }
            Row {
                id: status
                anchors.centerIn: parent
                spacing: 5
                StatusIcon {
                    source: Quickshell.iconPath(!bar.audio || bar.audio.muted ? "audio-volume-muted"
                        : bar.audio.volume < 0.35 ? "audio-volume-low"
                        : bar.audio.volume < 0.7 ? "audio-volume-medium" : "audio-volume-high")
                }
                StatusText {
                    visible: !!bar.audio && !bar.audio.muted
                    text: Math.round((bar.audio?.volume ?? 0) * 100) + "%"
                }
                Item {
                    id: batteryIcon
                    visible: bar.battery?.isPresent ?? false
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22
                    height: 14
                    readonly property real level: Math.min(1, Math.max(0, bar.battery?.percentage ?? 0))
                    readonly property color ink: bar.ui.keepAwake ? bar.colors.accent
                        : !UPower.onBattery ? bar.colors.good : level < 0.2 ? bar.colors.warning : bar.colors.ink
                    Rectangle {
                        width: 19
                        height: 12
                        y: 1
                        radius: 3
                        color: "transparent"
                        border.color: batteryIcon.ink
                        Rectangle {
                            visible: !bar.ui.keepAwake
                            x: 2; y: 2; height: 8
                            width: Math.round(15 * batteryIcon.level)
                            color: batteryIcon.ink
                            radius: 1
                        }
                        Row {
                            visible: bar.ui.keepAwake
                            anchors.centerIn: parent
                            spacing: 3
                            Repeater {
                                model: 2
                                Rectangle { width: 3; height: 7; radius: 1; color: batteryIcon.ink }
                            }
                        }
                    }
                    Rectangle { x: 20; y: 5; width: 2; height: 4; radius: 1; color: batteryIcon.ink }
                }
                StatusText {
                    visible: batteryIcon.visible
                    text: Math.round((bar.battery?.percentage ?? 0) * 100) + "%"
                    color: UPower.onBattery && bar.battery?.percentage < 0.2 ? bar.colors.warning : bar.colors.ink
                }
                Rectangle {
                    id: split
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: 14
                    color: Qt.alpha(bar.colors.muted, 0.45)
                }
                StatusText {
                    visible: bar.width >= 1100
                    text: controls.title
                    color: bar.colors.accent
                }
                StatusIcon {
                    source: Quickshell.iconPath(controls.expanded ? "go-down" : "go-up")
                }
            }
            MouseArea {
                id: controlHit
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onContainsMouseChanged: bar.hover(controls, containsMouse)
                onPressed: bar.hover(controls, false)
                onClicked: mouse => {
                    if (mouse.button === Qt.LeftButton) bar.ui.toggle("session", bar.screen.name)
                    else if (mouse.button === Qt.MiddleButton) {
                        if (controls.overBattery) bar.ui.toggleAwake()
                    } else if (controls.overBattery) bar.ui.cycleProfile()
                    else if (bar.audio) bar.audio.muted = !bar.audio.muted
                }
                onWheel: event => {
                    if (bar.audio) bar.audio.volume = Math.max(0, Math.min(1, bar.audio.volume + Math.sign(event.angleDelta.y) * 0.05))
                }
            }
        }
    }
}
