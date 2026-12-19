pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking

ColumnLayout {
    id: page
    required property var colors
    required property bool opened
    readonly property bool vpnEnabled: Quickshell.env("NIRI_SHELL_VPN") === "true"
    spacing: 14

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: summary.implicitHeight + 28
        radius: 12
        color: page.colors.raised
        ColumnLayout {
            id: summary
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 14 }
            spacing: 12
            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    color: page.colors.ink
                    text: "Wi-Fi"
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                }
                Chip {
                    colors: page.colors
                    enabled: Networking.wifiHardwareEnabled
                    selected: enabled && Networking.wifiEnabled
                    label: enabled ? Language.textFor("shared", selected ? "on" : "off")
                                   : Language.textFor("network", "unavailable")
                    onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                }
            }
            Text {
                Layout.fillWidth: true
                color: page.colors.muted
                textFormat: Text.PlainText
                elide: Text.ElideRight
                text: Networking.devices.values.filter(d => d.connected)
                    .map(d => d.networks.values.find(n => n.connected)?.name || d.name)
                    .join(" · ") || Language.textFor("network", "offline")
            }
            Chip {
                colors: page.colors
                icon: Quickshell.iconPath("preferences-system-network")
                label: Language.textFor("controlCenter", "editConnections")
                onClicked: Quickshell.execDetached(["nm-connection-editor"])
            }
        }
    }

    Loader {
        Layout.fillWidth: true
        Layout.fillHeight: true
        active: page.vpnEnabled
        sourceComponent: ColumnLayout {
            spacing: 10
            Text {
                color: page.colors.ink
                text: Language.textFor("controlCenter", "vpnProfiles")
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }
            VpnList {
                Layout.fillWidth: true
                Layout.fillHeight: true
                colors: page.colors
                opened: page.opened
            }
        }
    }
}
