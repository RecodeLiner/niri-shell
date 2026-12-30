import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: drawerRoot
    required property var ui
    required property Favorites favoriteApps
    required property Brightness backlight
    required property var colors
    required property var notes
    property bool initialized: false
    Component.onCompleted: initialized = true
    readonly property string page: initialized && ui.target === screen?.name ? ui.menu : ""
    readonly property bool opened: page !== ""
    readonly property bool calendar: page === "calendar"
    readonly property bool apps: page === "apps"
    readonly property bool shortcuts: page === "shortcuts"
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
    Menu {
        id: appMenu
        palette: drawerRoot.colors.controls
        property string appId: ""
        readonly property bool pinned: drawerRoot.favoriteApps.ids?.includes(appId) ?? false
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
            enabled: !!drawerRoot.favoriteApps.ids
            text: appMenu.pinned ? Language.textFor("menuLayer", "removeFavorite")
                                 : Language.textFor("menuLayer", "addFavorite")
            onTriggered: drawerRoot.favoriteApps.toggle(appMenu.appId)
        }
        MenuItem {
            enabled: !!drawerRoot.ui.pins.ids
            text: drawerRoot.ui.pins.ids?.includes(appMenu.appId)
                ? Language.textFor("menuLayer", "removeShortcut")
                : Language.textFor("menuLayer", "addShortcut")
            onTriggered: drawerRoot.ui.pins.toggle(appMenu.appId)
        }
    }
    function closeMenu() { ui.menu = "" }
    function escapeMenu() {
        if (power.pending) power.pending = null
        else closeMenu()
    }
    function launch(app) {
        if (!app) return
        closeMenu()
        ui.launch(app)
        browser.clearSearch()
    }
    function run(command) {
        closeMenu()
        Quickshell.execDetached(command)
    }
    onPageChanged: {
        if (!page) { appMenu.close(); return }
        if (page === "apps" || page === "shortcuts") favorites.positionViewAtBeginning()
        if (page === "apps") browser.reset()
        Qt.callLater(focusMenu)
    }
    function focusMenu() {
        if (!opened) return
        if (apps) browser.focusSearch()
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
                Text {
                    Layout.fillWidth: true
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                    color: drawerRoot.colors.ink
                    text: drawerRoot.calendar ? Language.textFor("menuLayer", "calendar")
                          : drawerRoot.shortcuts ? (favorites.hoveredName || Language.textFor("menuLayer", "shortcuts"))
                          : drawerRoot.page === "clipboard" ? Language.textFor("menuLayer", "clipboard")
                          : drawerRoot.apps ? Language.textFor("menuLayer", "applications") : drawerRoot.page === "inbox" ? Language.textFor("menuLayer", "notifications") : Language.textFor("menuLayer", "controlCenter")
                }
                Chip {
                    colors: drawerRoot.colors
                    visible: drawerRoot.page === "inbox" && drawerRoot.notes.length > 0
                    label: Language.textFor("menuLayer", "clearAll")
                    onClicked: Array.from(drawerRoot.notes).forEach(n => n.dismiss())
                }
                Chip { colors: drawerRoot.colors; label: "✕"; onClicked: drawerRoot.closeMenu() }
            }
            ColumnLayout {
                visible: (drawerRoot.shortcuts || (drawerRoot.apps && !browser.searching)) && favorites.count > 0
                Layout.fillWidth: true
                spacing: 5
                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    visible: !drawerRoot.shortcuts
                    text: Language.textFor("menuLayer", "favorites")
                          + (favorites.hoveredName ? "   ·   " + favorites.hoveredName : "")
                    color: drawerRoot.colors.muted
                    font.pixelSize: 13
                }
                FavoriteStrip {
                    id: favorites
                    Layout.fillWidth: true
                    Layout.preferredHeight: 66
                    colors: drawerRoot.colors
                    launchers: drawerRoot.shortcuts ? drawerRoot.ui.pins : drawerRoot.favoriteApps
                    onLaunch: app => drawerRoot.launch(app)
                    onMenuRequested: (app, area, mouse) => appMenu.showFor(app, area, mouse)
                }
            }
            Text {
                visible: drawerRoot.shortcuts && favorites.count === 0
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                color: drawerRoot.colors.muted
                text: Language.textFor("menuLayer", "shortcutHint")
            }
            AppBrowser {
                id: browser
                visible: drawerRoot.apps
                Layout.fillWidth: true
                Layout.fillHeight: true
                colors: drawerRoot.colors
                pending: !!power.pending
                sectionWidth: Math.min(188, card.width * 0.32)
                onEscapeRequested: drawerRoot.escapeMenu()
                onLaunch: app => drawerRoot.launch(app)
                onMenuRequested: (app, area, mouse) => appMenu.showFor(app, area, mouse)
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
                label: Language.textFor("menuLayer", "dnd")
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
                    text: Language.textFor("menuLayer", "noNotifications")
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
            ControlCenter {
                id: controls
                brightness: drawerRoot.backlight
                visible: drawerRoot.page === "session"
                Layout.fillWidth: true
                Layout.fillHeight: true
                colors: drawerRoot.colors
                ui: drawerRoot.ui
                onExecute: command => drawerRoot.run(command)
                onOpenSettings: drawerRoot.ui.openSettings()
                onOpenNetwork: {
                    power.pending = null
                    drawerRoot.ui.openSettings("network")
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
