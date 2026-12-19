import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: drawerRoot
    required property var ui
    required property var colors
    required property var notes
    property bool initialized: false
    Component.onCompleted: initialized = true
    readonly property string page: initialized && ui.target === screen?.name ? ui.menu : ""
    readonly property bool opened: page !== ""
    readonly property bool calendar: page === "calendar"
    readonly property bool apps: page === "apps"
    readonly property bool shortcuts: page === "shortcuts"
    readonly property var launchers: shortcuts ? ui.pins : ui.favorites
    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.layer: WlrLayer.Overlay
    // Keep the fast path on the desktop, but get out of the way of direct scanout.
    readonly property var focusedClient: ToplevelManager.activeToplevel
    readonly property bool fullscreenHere: !!focusedClient?.fullscreen
        && focusedClient.screens.some(output => output.name === drawerRoot.screen?.name)
    visible: opened || !fullscreenHere
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region {
        width: drawerRoot.opened ? drawerRoot.width : 0
        height: drawerRoot.opened ? drawerRoot.height : 0
    }
    exclusionMode: ExclusionMode.Ignore
    color: opened ? "#44081020" : "transparent"
    Catalog { id: catalog; search: query.text }
    Menu {
        id: appMenu
        palette: drawerRoot.colors.controls
        property string appId: ""
        readonly property bool pinned: drawerRoot.ui.favorites.ids?.includes(appId) ?? false
        popupType: Popup.Item
        enter: Transition {}
        exit: Transition {}
        function showFor(app, area, mouse) {
            appId = app.id
            const point = area.mapToItem(drawerRoot.contentItem, mouse.x, mouse.y)
            popup(drawerRoot.contentItem, point.x, point.y)
        }
        onClosed: drawerRoot.focusMenu()
        MenuItem {
            visible: !drawerRoot.shortcuts
            enabled: !!drawerRoot.ui.favorites.ids
            text: appMenu.pinned ? Language.pick("Remove from Favorites", "Убрать из избранного")
                                 : Language.pick("Add to Favorites", "Добавить в избранное")
            onTriggered: drawerRoot.ui.favorites.toggle(appMenu.appId)
        }
        MenuItem {
            enabled: !!drawerRoot.ui.pins.ids
            text: drawerRoot.ui.pins.ids?.includes(appMenu.appId)
                ? Language.pick("Remove shortcut", "Убрать из ярлыков")
                : Language.pick("Add shortcut", "Добавить в ярлыки")
            onTriggered: drawerRoot.ui.pins.toggle(appMenu.appId)
        }
    }
    property bool vpnFromControls: false
    function closeMenu() { ui.menu = "" }
    function escapeMenu() {
        if (power.pending) power.pending = null
        else if (vpnFromControls && page === "vpn") {
            vpnFromControls = false
            ui.menu = "session"
        } else closeMenu()
    }
    function launch(app) {
        if (!app) return
        closeMenu()
        ui.launch(app)
    }
    function run(command) {
        closeMenu()
        Quickshell.execDetached(command)
    }
    onOpenedChanged: {
        if (!opened) { vpnFromControls = false; appMenu.close(); return }
        if (apps || shortcuts) favorites.positionViewAtBeginning()
        if (apps) {
            catalog.selected = "all"
            query.text = ""
            sections.positionViewAtBeginning()
            results.currentIndex = 0
            results.positionViewAtBeginning()
        }
        Qt.callLater(focusMenu)
    }
    function focusMenu() {
        if (!opened) return
        if (apps) query.forceActiveFocus()
        else if (page === "clipboard") clips.focusSearch()
        else card.forceActiveFocus()
    }
    MouseArea { anchors.fill: parent; onClicked: drawerRoot.closeMenu() }
    Rectangle {
        id: card
        visible: drawerRoot.opened
        width: Math.min(drawerRoot.calendar ? 362 : drawerRoot.shortcuts ? Math.max(300, Math.min(780, favorites.count * 104 + 32)) : drawerRoot.apps ? Math.max(580, Math.min(740, parent.width * 0.34)) : 484, parent.width - 24)
        height: Math.min(parent.height - 64, drawerRoot.calendar ? 360 : drawerRoot.shortcuts ? 150 : drawerRoot.page === "session" ? controls.contentHeight + 114
                         : Math.max(420, Math.min(680, parent.height * 0.50)) + (drawerRoot.apps ? 98 : 0))
        x: drawerRoot.apps || drawerRoot.shortcuts ? 12 : parent.width - width - 12
        y: parent.height - height - 46
        radius: drawerRoot.colors.panelRadius
        color: drawerRoot.colors.surfaceBackground
        border.color: drawerRoot.colors.raised
        Window.onActiveChanged: if (Window.active) Qt.callLater(drawerRoot.focusMenu)
        Keys.onEscapePressed: drawerRoot.escapeMenu()
        MouseArea { anchors.fill: parent }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                Chip {
                    visible: drawerRoot.vpnFromControls && drawerRoot.page === "vpn"
                    colors: drawerRoot.colors
                    label: "←"
                    onClicked: drawerRoot.escapeMenu()
                }
                Text {
                    Layout.fillWidth: true
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                    color: drawerRoot.colors.ink
                    text: drawerRoot.calendar ? Language.pick("Calendar", "Календарь")
                          : drawerRoot.shortcuts ? (favorites.hoveredName || Language.pick("Shortcuts", "Ярлыки"))
                          : drawerRoot.page === "clipboard" ? Language.pick("Clipboard", "Буфер обмена")
                          : drawerRoot.apps ? Language.pick("Applications", "Приложения") : drawerRoot.page === "inbox" ? Language.pick("Notifications", "Уведомления") : drawerRoot.page === "vpn" ? "VPN" : Language.pick("Control Center", "Центр управления")
                }
                Chip {
                    colors: drawerRoot.colors
                    visible: drawerRoot.page === "inbox" && drawerRoot.notes.length > 0
                    label: Language.pick("Clear all", "Очистить")
                    onClicked: Array.from(drawerRoot.notes).forEach(n => n.dismiss())
                }
                Chip { colors: drawerRoot.colors; label: "✕"; onClicked: drawerRoot.closeMenu() }
            }
            ColumnLayout {
                visible: (drawerRoot.shortcuts || drawerRoot.apps) && !query.text && favorites.count > 0
                Layout.fillWidth: true
                spacing: 5
                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    visible: !drawerRoot.shortcuts
                    text: Language.pick("Favorites", "Избранное")
                          + (favorites.hoveredName ? "   ·   " + favorites.hoveredName : "")
                    color: drawerRoot.colors.muted
                    font.pixelSize: 13
                }
                ListView {
                    id: favorites
                    Layout.fillWidth: true
                    Layout.preferredHeight: 66
                    orientation: ListView.Horizontal
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true
                    model: drawerRoot.launchers.apps
                    readonly property real cellWidth: Math.min(116, Math.max(80, width / Math.max(1, count)))
                    readonly property string hoveredName: itemAtIndex(hoveredIndex)?.modelData.name ?? ""
                    property int hoveredIndex: -1
                    property int dragging: -1
                    onModelChanged: hoveredIndex = -1
                    onVisibleChanged: if (!visible) hoveredIndex = -1
                    property real pointerX: 0
                    readonly property int destination: Math.max(0, Math.min(count - 1,
                        Math.floor((contentX + pointerX) / cellWidth)))
                    Timer {
                        interval: 30
                        repeat: true
                        running: favorites.dragging >= 0 && (favorites.pointerX < 24 || favorites.pointerX > favorites.width - 24)
                        onTriggered: favorites.scrollBy(favorites.pointerX < 24 ? -10 : 10)
                    }
                    function scrollBy(delta) {
                        contentX = Math.max(0, Math.min(Math.max(0, contentWidth - width), contentX + delta))
                    }
                    ScrollBar.horizontal: ScrollBar { palette: drawerRoot.colors.controls }
                    delegate: Item {
                        id: favorite
                        required property var modelData
                        required property int index
                        width: favorites.cellWidth
                        opacity: favorites.dragging === index ? 0.5 : 1
                        height: 60
                        Rectangle {
                            anchors.fill: parent
                            anchors.leftMargin: 3
                            anchors.rightMargin: 3
                            radius: 16
                            color: drawerRoot.colors.raised
                            opacity: favoriteHit.containsMouse ? 1 : 0.6
                            border.width: favorites.dragging >= 0 && favorites.destination === favorite.index ? 2 : 0
                            border.color: drawerRoot.colors.accent
                        }
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 5
                            width: 28
                            height: 28
                            sourceSize.width: width * Screen.devicePixelRatio
                            sourceSize.height: height * Screen.devicePixelRatio
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            source: Quickshell.iconPath(favorite.modelData.icon, "application-x-executable")
                        }
                        Text {
                            y: 37
                            width: parent.width - 14
                            anchors.horizontalCenter: parent.horizontalCenter
                            horizontalAlignment: Text.AlignHCenter
                            text: favorite.modelData.name
                            textFormat: Text.PlainText
                            font.pixelSize: 12
                            color: drawerRoot.colors.ink
                            elide: Text.ElideRight
                        }
                        MouseArea {
                            id: favoriteHit
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            preventStealing: true
                            onEntered: favorites.hoveredIndex = favorite.index
                            onExited: if (favorites.hoveredIndex === favorite.index) favorites.hoveredIndex = -1
                            property real startX: 0
                            property bool moved: false
                            cursorShape: moved && pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                            onPressed: mouse => {
                                moved = false
                                startX = mapToItem(favorites, mouse.x, mouse.y).x
                            }
                            onPositionChanged: mouse => {
                                if (!(pressedButtons & Qt.LeftButton)) return
                                const x = mapToItem(favorites, mouse.x, mouse.y).x
                                if (!moved && Math.abs(x - startX) < Qt.styleHints.startDragDistance) return
                                moved = true
                                favorites.pointerX = x
                                favorites.dragging = favorite.index
                            }
                            onCanceled: favorites.dragging = -1
                            onReleased: mouse => {
                                if (!moved) return
                                const target = favorites.model[favorites.destination]
                                favorites.dragging = -1
                                if (target && mouse.y >= 0 && mouse.y < height)
                                    drawerRoot.launchers.move(favorite.modelData.id, target.id)
                            }
                            onClicked: mouse => {
                                if (moved) return
                                if (mouse.button === Qt.RightButton) appMenu.showFor(favorite.modelData, favoriteHit, mouse)
                                else drawerRoot.launch(favorite.modelData)
                            }
                        }
                    }
                    WheelHandler {
                        orientation: Qt.Vertical
                        onWheel: event => favorites.scrollBy(-event.angleDelta.y)
                    }
                }
            }
            Text {
                visible: drawerRoot.shortcuts && favorites.count === 0
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                color: drawerRoot.colors.muted
                text: Language.pick("Right-click an app to add a shortcut.", "Нажми ПКМ по приложению и выбери «Добавить в ярлыки».")
            }
            TextField {
                palette: drawerRoot.colors.controls
                id: query
                enabled: !power.pending
                focus: drawerRoot.apps && !power.pending
                visible: drawerRoot.apps
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                color: drawerRoot.colors.ink
                placeholderText: Language.pick("Search in ", "Поиск в разделе «") + catalog.current.title + Language.pick("", "»")
                placeholderTextColor: drawerRoot.colors.muted
                font.pixelSize: 15
                leftPadding: 14
                background: Rectangle { radius: 9; color: drawerRoot.colors.raised }
                Keys.onDownPressed: results.incrementCurrentIndex()
                Keys.onUpPressed: results.decrementCurrentIndex()
                Keys.onEscapePressed: drawerRoot.escapeMenu()
                onAccepted: drawerRoot.launch(results.model[Math.max(0, results.currentIndex)])
                onTextChanged: {
                    results.currentIndex = 0
                    results.positionViewAtBeginning()
                }
            }
            RowLayout {
                visible: drawerRoot.apps
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12
                ListView {
                    id: sections
                    Layout.preferredWidth: Math.min(188, card.width * 0.32)
                    Layout.fillHeight: true
                    clip: true
                    spacing: 3
                    model: catalog.sections
                    ScrollBar.vertical: ScrollBar { palette: drawerRoot.colors.controls }
                    delegate: Rectangle {
                        id: group
                        required property var modelData
                        readonly property bool chosen: catalog.current.key === modelData.key
                        width: sections.width - 6
                        height: 34
                        radius: 7
                        color: chosen ? drawerRoot.colors.accent : hit.containsMouse ? drawerRoot.colors.raised : "transparent"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 9
                            anchors.rightMargin: 9
                            Text {
                                Layout.fillWidth: true
                                color: group.chosen ? drawerRoot.colors.surface : drawerRoot.colors.ink
                                text: group.modelData.title
                                font.pixelSize: 13
                                elide: Text.ElideRight
                            }
                            Text {
                                color: group.chosen ? drawerRoot.colors.surface : drawerRoot.colors.muted
                                text: group.modelData.apps.length
                                font.pixelSize: 12
                            }
                        }
                        MouseArea {
                            id: hit
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                catalog.selected = group.modelData.key
                                query.forceActiveFocus()
                            }
                        }
                    }
                }
                ListView {
                    id: results
                    reuseItems: true
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { palette: drawerRoot.colors.controls }
                    model: catalog.results
                    onModelChanged: {
                        currentIndex = model.length ? 0 : -1
                        positionViewAtBeginning()
                    }
                    delegate: Rectangle {
                        id: entry
                        required property var modelData
                        required property int index
                        width: results.width - 10
                        height: 45
                        radius: 8
                        color: over.containsMouse || ListView.isCurrentItem ? drawerRoot.colors.raised : "transparent"
                        Image {
                            id: appIcon
                            x: 10
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24
                            height: 24
                            fillMode: Image.PreserveAspectFit
                            sourceSize.width: width * Screen.devicePixelRatio
                            sourceSize.height: height * Screen.devicePixelRatio
                            asynchronous: true
                            source: Quickshell.iconPath(entry.modelData.icon, "application-x-executable")
                        }
                        Text {
                            anchors { left: appIcon.right; leftMargin: 12; right: parent.right; verticalCenter: parent.verticalCenter }
                            text: entry.modelData.name
                            textFormat: Text.PlainText
                            color: drawerRoot.colors.ink
                            elide: Text.ElideRight
                            font.pixelSize: 14
                        }
                        MouseArea {
                            id: over
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton) appMenu.showFor(entry.modelData, over, mouse)
                                else drawerRoot.launch(entry.modelData)
                            }
                        }
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: results.count === 0
                        color: drawerRoot.colors.muted
                        text: Language.pick("No matches", "Ничего не найдено")
                    }
                }
            }
            MonthView {
                visible: drawerRoot.calendar
                colors: drawerRoot.colors
                Layout.fillWidth: true
                Layout.fillHeight: true
            }
            Chip {
                visible: drawerRoot.page === "inbox"
                colors: drawerRoot.colors
                selected: drawerRoot.ui.doNotDisturb
                label: Language.pick("Do not disturb", "Не беспокоить")
                onClicked: drawerRoot.ui.toggleDnd()
            }
            ListView {
                id: history
                visible: drawerRoot.page === "inbox"
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 8
                model: Array.from(drawerRoot.notes).reverse()
                ScrollBar.vertical: ScrollBar { palette: drawerRoot.colors.controls }
                delegate: Notice {
                    required property var modelData
                    width: history.width - 10
                    colors: drawerRoot.colors
                    note: modelData
                }
                Text {
                    anchors.centerIn: parent
                    visible: history.count === 0
                    color: drawerRoot.colors.muted
                    text: Language.pick("No notifications", "Новых уведомлений нет")
                }
            }
            ClipboardHistory {
                id: clips
                Layout.fillWidth: true
                Layout.fillHeight: true
                colors: drawerRoot.colors
                visible: drawerRoot.page === "clipboard"
                opened: drawerRoot.opened && drawerRoot.page === "clipboard"
                onCloseRequested: drawerRoot.closeMenu()
            }
            VpnList {
                Layout.fillWidth: true
                Layout.fillHeight: true
                colors: drawerRoot.colors
                visible: drawerRoot.page === "vpn"
                opened: drawerRoot.opened && drawerRoot.page === "vpn"
                onCloseRequested: drawerRoot.closeMenu()
                onSelected: command => drawerRoot.run(command)
            }
            ControlCenter {
                id: controls
                visible: drawerRoot.page === "session"
                Layout.fillWidth: true
                Layout.fillHeight: true
                colors: drawerRoot.colors
                ui: drawerRoot.ui
                onExecute: command => drawerRoot.run(command)
                onOpenSettings: drawerRoot.ui.openSettings()
                onOpenVpn: {
                    power.pending = null
                    drawerRoot.vpnFromControls = true
                    drawerRoot.ui.menu = "vpn"
                }
            }
            PowerActions {
                id: power
                visible: drawerRoot.apps || drawerRoot.page === "session"
                Layout.fillWidth: true
                colors: drawerRoot.colors
                onPendingChanged: {
                    if (pending) card.forceActiveFocus()
                    else if (drawerRoot.opened) drawerRoot.focusMenu()
                }
                onExecute: command => drawerRoot.run(command)
            }
        }
    }
}
