import QtQuick
import Quickshell.Wayland
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray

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
    required property var widgets
    required property date time
    required property int count
    readonly property var spaces: wm.spaces.filter(s => s.output === screen.name).sort((a,b) => a.idx - b.idx)
    readonly property var current: spaces.find(s => s.is_active)
    // Coordinates are local to the workspace, including on secondary outputs.
    readonly property int cornerRadius: {
        const radius = colors.panelRadius
        if (!radius || !current || !screen) return radius
        // maximize-column keeps the 8px Niri gaps. Allow one pixel for fractional scaling.
        const margin = 8 + 1
        const bottom = screen.height - exclusiveZone
        const filled = wm.windows.some(w => {
            if (w.workspace_id !== current.id) return false
            const pos = w.layout?.tile_pos_in_workspace_view
            const size = w.layout?.tile_size
            return pos && size && pos[0] <= margin && pos[1] <= margin
                && pos[0] + size[0] >= screen.width - margin
                && pos[1] + size[1] >= bottom - margin
        })
        return filled ? 0 : radius
    }
    anchors { left: true; right: true; bottom: true }
    implicitHeight: 38
    exclusiveZone: 38
    color: "transparent"
    Rectangle {
        anchors.fill: parent
        color: bar.colors.surfaceBackground
        topLeftRadius: bar.cornerRadius
        topRightRadius: bar.cornerRadius
    }
    IdleInhibitor {
        window: bar
        enabled: bar.ui.keepAwake
    }
    // Keep the same layer focus policy while the pointer moves into the popup.
    WlrLayershell.keyboardFocus: (strip.interacting || taskMenu.visible)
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
    // Native Qt drag-and-drop works across the separate Wayland panel surfaces.
    DropArea {
        id: taskDrop
        anchors.fill: parent
        z: 2
        keys: ["application/x-niri-shell-task"]
        enabled: !!bar.wm.draggedWindow && bar.wm.draggedWindow.output !== bar.screen?.name
        onDropped: drop => {
            if (bar.wm.moveDraggedWindow(bar.screen.name)) drop.accept(Qt.MoveAction)
        }
        Rectangle {
            anchors.fill: parent
            visible: taskDrop.containsDrag
            radius: bar.cornerRadius
            color: Qt.alpha(bar.colors.accent, 0.14)
            border.color: bar.colors.accent
            border.width: 2
        }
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
        visible: !!bar.hintTarget && !bar.wm.draggedWindow && !delay.running && !taskMenu.visible && !bar.ui.menu && caption.text.length > 0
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
        x: bar.cornerRadius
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
            label: Language.textFor("bar", "apps")
            ink: colors.accent
            hint: Language.textFor("bar", "overviewHint")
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
                border.width: modelData.is_urgent ? 2 : 0
                border.color: bar.colors.warning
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
            hint: Language.textFor("bar", "shortcuts")
            Accessible.name: hint
            onClicked: bar.ui.toggle("shortcuts", bar.screen.name)
        }
        Divider {}
        TaskStrip {
            id: strip
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredHeight: 28
            colors: bar.colors
            wm: bar.wm
            outputName: bar.screen?.name ?? ""
            workspaceId: bar.current?.id
            onHintRequested: (task, active) => bar.hover(task, active)
            onFocusWindow: windowId => bar.wm.action("focus-window", "--id", String(windowId))
            onNewWindow: app => bar.ui.newWindow(app)
            onMenuRequested: (task, app, win) => taskMenu.openFor(task, app, win)
        }
        Divider {}
        Repeater {
            model: bar.widgets
            delegate: BarChip {
                required property var modelData
                colors: bar.colors
                label: modelData.label
                ink: modelData.online ? colors.good : colors.muted
                hint: modelData.hint
                onClicked: modelData.toggle()
            }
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
            hint: bar.wm.caps.active ? Language.textFor("bar", "capsLock") : ""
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
            label: bar.time.toLocaleString(Language.dateLocale, "ddd, d MMM   HH:mm:ss") + (bar.ui.doNotDisturb ? "  ·  ☾" : "") + (bar.count ? "  • " + bar.count : "")
            hint: Language.textFor("bar", "calendarHint")
            onClicked: bar.ui.toggle("calendar", bar.screen.name)
            onRightClicked: bar.ui.toggle("inbox", bar.screen.name)
        }
        StatusButton {
            id: controls
            Layout.leftMargin: 4
            colors: bar.colors
            expanded: bar.ui.menu === "session" && bar.ui.target === bar.screen.name
            showTitle: bar.width >= 1100
            keepAwake: bar.ui.keepAwake
            onHintRequested: active => bar.hover(controls, active)
            onTogglePanel: bar.ui.toggle("session", bar.screen.name)
            onToggleAwake: bar.ui.toggleAwake()
            onCycleProfile: bar.ui.cycleProfile()
        }
    }
}
