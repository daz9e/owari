pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.services.network
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.owari.sidebarRight

SidebarPage {
    id: root
    title: Translation.tr("Wi-Fi")
    busy: Network.wifiScanning
    detailsCommand: Network.ethernet ? Config.options.apps.networkEthernet : Config.options.apps.network

    readonly property bool wifiReady: Network.wifiEnabled && Network.wifiStatus !== "disabled"
    onWifiReadyChanged: if (wifiReady) Network.rescanWifi()
    Component.onCompleted: if (wifiReady) Network.rescanWifi()

    SidebarGroup {
        SidebarRow {
            icon: "wifi"
            on: Network.wifiEnabled
            title: Translation.tr("Use Wi-Fi")
            onClicked: Network.toggleWifi()
            StyledSwitch {
                checked: Network.wifiEnabled
                onToggled: Network.toggleWifi()
            }
        }
    }
    SidebarGroup {
        visible: Network.wifiEnabled
        title: Translation.tr("Networks")

        Repeater {
            model: ScriptModel {
                values: Network.friendlyWifiNetworks
            }
            SidebarRow {
                id: row
                required property WifiAccessPoint modelData
                readonly property bool active: modelData?.active ?? false
                readonly property bool connecting: Network.wifiConnectTarget === modelData && !active
                readonly property int strength: modelData?.strength ?? 0
                tone: 1
                on: active
                selected: active
                icon: strength > 80 ? "signal_wifi_4_bar" : strength > 60 ? "network_wifi_3_bar" : strength > 40 ? "network_wifi_2_bar" : strength > 20 ? "network_wifi_1_bar" : "signal_wifi_0_bar"
                title: modelData?.ssid || Translation.tr("Unknown")
                subtitle: active ? Translation.tr("Connected") : connecting ? Translation.tr("Connecting") : ""
                onClicked: if (!active && !connecting && !modelData.askingPassword) Network.connectToWifiNetwork(modelData)

                SidebarSymbol {
                    visible: (row.modelData?.isSecure ?? false) && !row.active
                    text: "lock"
                    iconSize: Appearance.font.pixelSize.larger
                }
                below: [
                    RowLayout {
                        visible: row.modelData?.askingPassword ?? false
                        Layout.fillWidth: true
                        onVisibleChanged: {
                            if (!visible) return;
                            passwordField.forceActiveFocus();
                            passwordField.selectAll(); // Typing replaces the wrong password
                        }

                        MaterialTextField {
                            id: passwordField
                            Layout.fillWidth: true
                            placeholderText: Translation.tr("Password")
                            echoMode: TextInput.Password
                            inputMethodHints: Qt.ImhSensitiveData
                            onAccepted: Network.changePassword(row.modelData, text)
                        }
                        SidebarIconButton {
                            buttonIcon: "close"
                            tooltip: Translation.tr("Cancel")
                            onClicked: row.modelData.askingPassword = false
                        }
                        SidebarIconButton {
                            toggled: true
                            buttonIcon: "check"
                            tooltip: Translation.tr("Connect")
                            onClicked: Network.changePassword(row.modelData, passwordField.text)
                        }
                    },
                    DialogButton {
                        visible: row.active && !row.modelData.isSecure
                        buttonText: Translation.tr("Open network portal")
                        onClicked: {
                            Network.openPublicWifiPortal();
                            GlobalStates.sidebarRightOpen = false;
                        }
                    }
                ]
            }
        }
    }
}
