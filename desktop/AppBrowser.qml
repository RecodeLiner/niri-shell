pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell
import QtQuick.Layouts

ColumnLayout {
    id: browser
    required property var colors
    required property bool pending
    required property real sectionWidth
    readonly property bool searching: query.text.length > 0
    signal launch(var app)
    signal menuRequested(var app, Item area, var mouse)
    signal escapeRequested()

    function focusSearch() { query.forceActiveFocus() }
    function clearSearch() { query.clear() }
    function reset() {
        catalog.selected = "all"
        query.clear()
        sections.positionViewAtBeginning()
        results.currentIndex = 0
        results.positionViewAtBeginning()
    }

    spacing: 10
    Catalog { id: catalog; search: query.text }
    TextField {
        palette: browser.colors.controls
        id: query
        enabled: !browser.pending
        focus: browser.visible && !browser.pending
        Layout.fillWidth: true
        Layout.preferredHeight: 42
        color: browser.colors.ink
        placeholderText: Language.textFor("menuLayer", "searchIn").arg(catalog.current.title)
        placeholderTextColor: browser.colors.muted
        font.pixelSize: 15
        leftPadding: 14
        background: Rectangle { radius: 9; color: browser.colors.raised }
        Keys.onDownPressed: results.incrementCurrentIndex()
        Keys.onUpPressed: results.decrementCurrentIndex()
        Keys.onEscapePressed: browser.escapeRequested()
        onAccepted: browser.launch(results.model[Math.max(0, results.currentIndex)])
        onTextChanged: {
            results.currentIndex = 0
            results.positionViewAtBeginning()
        }
    }
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 12
        ListView {
            id: sections
            Layout.preferredWidth: browser.sectionWidth
            Layout.fillHeight: true
            clip: true
            spacing: 3
            model: catalog.sections
            ScrollBar.vertical: ScrollBar { palette: browser.colors.controls }
            delegate: Rectangle {
                id: group
                required property var modelData
                readonly property bool chosen: catalog.current.key === modelData.key
                width: sections.width - 6
                height: 34
                radius: 7
                color: chosen ? browser.colors.accent : hit.containsMouse ? browser.colors.raised : "transparent"
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 9
                    anchors.rightMargin: 9
                    Text {
                        Layout.fillWidth: true
                        color: group.chosen ? browser.colors.surface : browser.colors.ink
                        text: group.modelData.title
                        font.pixelSize: 13
                        elide: Text.ElideRight
                    }
                    Text {
                        color: group.chosen ? browser.colors.surface : browser.colors.muted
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
            ScrollBar.vertical: ScrollBar { palette: browser.colors.controls }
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
                color: over.containsMouse || ListView.isCurrentItem ? browser.colors.raised : "transparent"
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
                    color: browser.colors.ink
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
                        if (mouse.button === Qt.RightButton) browser.menuRequested(entry.modelData, over, mouse)
                        else browser.launch(entry.modelData)
                    }
                }
            }
            Text {
                anchors.centerIn: parent
                visible: results.count === 0
                color: browser.colors.muted
                text: Language.textFor("menuLayer", "emptySearch")
            }
        }
    }
}
