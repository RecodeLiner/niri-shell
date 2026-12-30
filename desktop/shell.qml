//@ pragma IconTheme Papirus-Dark
//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

ShellRoot {
    id: shell
    readonly property Appearance appearance: Appearance { dark: paletteState.dark }
    LazyLoader {
        id: settingsWindow
        SettingsWindow {
            settings: shell.appearance
            colors: paletteState
        }
    }
    IpcHandler {
        target: "settings"
        function open(): void { shell.openSettings() }
    }
    function openSettings(section = "") {
        menu = ""
        settingsWindow.active = true
        if (section) settingsWindow.item.section = section
        settingsWindow.item.show()
        settingsWindow.item.requestActivate()
    }
    Theme {
        id: paletteState
        mode: shell.appearance.themeMode
        schedule: shell.appearance.schedule
        coordinates: shell.appearance.coordinates
        accentSource: shell.appearance.accent
        transparency: shell.appearance.transparency
        panelRadius: shell.appearance.panelRadius
    }
    NiriAccent { accent: paletteState.accent }
    DesktopTheme {
        dark: paletteState.dark
        mode: paletteState.publicMode
        accent: shell.appearance.accent || paletteState.accent.toString()
    }
    // Keep the original shared list as the starting point for each output.
    readonly property Favorites favoriteDefaults: Favorites {}
    readonly property Favorites pins: Favorites {
        fileName: "pinned.json"
        defaults: "NIRI_PINNED"
    }
    function launch(app, action = null) {
        const command = Array.from((action || app).command)
        if (!command.length) return
        // Enter the scope before the app can fork children into quickshell.service.
        const args = ["systemd-run", "--user", "--scope", "--collect",
                      "--slice=app.slice", "--expand-environment=no"]
        if (app.workingDirectory) args.push("--working-directory=" + app.workingDirectory)
        args.push("--")
        if (app.runInTerminal) args.push("xdg-terminal-exec", "--")
        Quickshell.execDetached(args.concat(command))
    }
    function newWindow(app) {
        // Match desktop action IDs, independent of the current UI language.
        const action = Array.from(app.actions).find(a => /^new[-_]?(empty[-_]?)?window$/i.test(a.id))
        launch(app, action)
    }
    Desktop { id: desktop }
    FileView {
        id: widgetFile
        path: Quickshell.env("NIRI_SHELL_WIDGETS") || ""
        blockLoading: true
        printErrors: path !== ""
        readonly property var widgets: {
            if (!path) return []
            try {
                const entries = JSON.parse(text())
                return Array.isArray(entries) ? entries : []
            } catch (error) {
                console.warn("Invalid service widgets", error)
                return []
            }
        }
    }
    // One observer per service widget, shared across all outputs.
    Variants {
        id: serviceWidgets
        model: widgetFile.widgets
        delegate: ServiceWidget {}
    }
    IpcHandler {
        target: "language"
        function set(tag: string): void { Language.preference = Language.normalize(tag) || "auto" }
        function translations(): string {
            const widgets = Object.create(null)
            for (const entry of widgetFile.widgets) widgets[entry.id] = entry.translations
            const shared = Object.create(null)
            for (const [tag, data] of Object.entries(Language.catalogs)) shared[tag] = data.shared || {}
            return JSON.stringify({ shell: Language.catalogs, shared, widgets }, null, 2)
        }
    }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].filter(Boolean) }
    ResumeClock { id: clock; precision: SystemClock.Seconds }

    property bool keepAwake: false
    function toggleAwake() { keepAwake = !keepAwake }
    signal panelPressed()
    property string menu: ""
    property string target: ""
    readonly property string focused: desktop.output || Quickshell.screens[0]?.name || ""
    MonitorEdid { id: monitorIds }
    BrightnessKeys { id: brightnessKeys; focused: shell.focused }
    function toggle(which, output) {
        const closing = menu === which && target === output
        target = output
        menu = closing ? "" : which
    }
    IpcHandler {
        target: "launcher"
        function toggle(): void { shell.toggle("apps", shell.focused) }
    }

    IpcHandler {
        target: "clipboard"
        function toggle(): void { shell.toggle("clipboard", shell.focused) }
    }
    readonly property var profiles: [
        [PowerProfile.PowerSaver, Language.textFor("shell", "powerSaver")],
        [PowerProfile.Balanced, Language.textFor("shell", "balanced")],
        [PowerProfile.Performance, Language.textFor("shell", "performance")]
    ].slice(0, PowerProfiles.hasPerformanceProfile ? 3 : 2)
    readonly property int profileIndex: profiles.findIndex(p => p[0] === PowerProfiles.profile)
    readonly property string profileName: profiles[profileIndex]?.[1] ?? ""
    function setProfile(value) { PowerProfiles.profile = value }
    function cycleProfile() {
        setProfile(profiles[(profileIndex + 1) % profiles.length][0])
    }
    IpcHandler {
        target: "power"
        function cycle(): void { shell.cycleProfile() }
    }
    Connections {
        target: PowerProfiles
        function onProfileChanged() {
            if (!shell.menu && shell.profileName)
                Quickshell.execDetached(["notify-send", "-t", "1800", Language.textFor("shell", "powerProfile"), shell.profileName])
        }
    }

    FileView {
        id: quietMode
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
            + "/quickshell/niri/do-not-disturb"
        blockLoading: true
        atomicWrites: true
        printErrors: false
        onSaveFailed: console.warn("Could not save Do Not Disturb", error)
    }
    readonly property bool doNotDisturb: quietMode.text().trim() === "on"
    function toggleDnd() { quietMode.setText(doNotDisturb ? "off" : "on") }
    // A notification received in quiet mode belongs in history only.
    property bool suppressToast: false
    onDoNotDisturbChanged: if (doNotDisturb) suppressToast = true
    property var latest: null
    property string toastOutput: ""
    function notificationOutput() {
        const active = ToplevelManager.activeToplevel
        if (!active?.fullscreen) return focused
        const spare = Quickshell.screens.find(s => s.name !== focused
            && !ToplevelManager.toplevels.values.some(w => w.fullscreen
                && w.screens.some(screen => screen.name === s.name)))
        // Leave the notification in the inbox when every display is fullscreen.
        return spare?.name ?? ""
    }
    NotificationServer {
        id: inbox
        bodySupported: true
        actionsSupported: true
        keepOnReload: true
        onNotification: note => {
            note.tracked = true
            shell.suppressToast = shell.doNotDisturb
            // Choose once. A visible toast should not follow focus.
            shell.toastOutput = shell.notificationOutput()
            shell.latest = note
            hideToast.interval = note.expireTimeout > 0 ? Math.max(1000, note.expireTimeout) : 6000
            hideToast.restart()
            const notes = inbox.trackedNotifications.values
            if (notes.length > 50) notes[0].dismiss()
        }
    }
    Timer {
        id: hideToast
        onTriggered: {
            if (shell.latest?.transient) shell.latest.expire()
            shell.latest = null
        }
    }
    Variants {
        model: Quickshell.screens
        delegate: Scope {
            id: output
            required property var modelData
            Brightness {
                id: displayLight
                monitors: monitorIds
                outputName: output.modelData.name
                opened: shell.menu === "session" && shell.target === outputName
                onFeedback: value => {
                    if (!opened) level.showLevel("brightness", value)
                }
                onFailed: Quickshell.execDetached(["notify-send", Language.textFor("controlCenter", "brightness"),
                    Language.textFor("controlCenter", "brightnessFailed") + " · " + outputName])
            }
            Connections {
                target: brightnessKeys
                function onAdjust(name, delta) {
                    if (name === output.modelData.name) displayLight.adjust(delta)
                }
            }
            LevelOsd { id: level; screen: output.modelData; colors: paletteState }
            Connections {
                target: Pipewire.defaultAudioSink?.ready ? Pipewire.defaultAudioSink.audio : null
                function updateLevel() {
                    if (!target || shell.focused !== output.modelData.name || displayLight.opened) return
                    level.showLevel(target.muted ? "muted" : "volume", target.muted ? 0 : target.volume * 100)
                }
                function onVolumesChanged() { updateLevel() }
                function onMutedChanged() { updateLevel() }
            }
            PanelWindow {
                screen: modelData
                anchors { top: true; bottom: true; left: true; right: true }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Background
                WlrLayershell.namespace: "niri-wallpaper"
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                mask: Region {}
                color: "transparent"
                Image {
                    anchors.fill: parent
                    readonly property string mode: shell.appearance.activeMode
                    readonly property string custom: shell.appearance.wallpapers[mode].source
                    source: custom || shell.appearance.defaultImage(mode)
                    retainWhileLoading: true
                    readonly property int mountainWidth: Math.ceil(Math.max(width, height * 16 / 9) * Screen.devicePixelRatio)
                    sourceSize: !custom ? Qt.size(mountainWidth, -1) : /\.svg$/i.test(source.toString())
                        ? Qt.size(Math.ceil(width * Screen.devicePixelRatio),
                                  Math.ceil(height * Screen.devicePixelRatio))
                        : Qt.size(-1, -1)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    autoTransform: true
                    Image {
                        anchors.fill: parent
                        source: parent.status === Image.Error && parent.custom
                            ? shell.appearance.defaultImage(parent.mode) : ""
                        sourceSize.width: parent.mountainWidth
                        fillMode: Image.PreserveAspectCrop
                    }
                }
            }
            Bar {
                screen: modelData
                ui: shell
                colors: paletteState
                wm: desktop
                widgets: serviceWidgets.instances
                time: clock.date
                count: inbox.trackedNotifications.values.length
                onFirstFrame: {
                    console.info("Panel first frame", output.modelData.name)
                    if (!drawer.active) drawer.activeAsync = true
                }
            }
            // Defer the launcher, calendar and control center until the bar is drawn.
            // A shortcut during startup can still open the menu synchronously.
            LazyLoader {
                id: drawer
                readonly property bool requested: shell.target === output.modelData.name && shell.menu !== ""
                onRequestedChanged: if (requested && !active) active = true
                Component.onCompleted: if (requested) active = true
                MenuLayer {
                    screen: output.modelData
                    backlight: displayLight
                    favoriteApps: MonitorFavorites {
                        outputName: output.modelData.name
                        edid: monitorIds.resolve(outputName)
                        defaultIds: shell.favoriteDefaults.ids
                    }
                    ui: shell
                    colors: paletteState
                    notes: inbox.trackedNotifications.values
                }
            }
            Toast {
                screen: modelData
                colors: paletteState
                note: shell.latest
                visible: !shell.suppressToast && !!note && note.tracked && shell.toastOutput === modelData.name && !shell.menu
            }
        }
    }
}
