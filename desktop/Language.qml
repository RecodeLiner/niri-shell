pragma Singleton
import QtQuick

QtObject {
    readonly property bool russian: Qt.locale().name.startsWith("ru")
    function pick(en, ru) { return russian ? ru : en }
}
