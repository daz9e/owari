pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.owari.sidebarRight

SidebarPage {
    id: root
    title: Translation.tr("Bluetooth")
    busy: Bluetooth.defaultAdapter?.discovering ?? false
    detailsCommand: Config.options.apps.bluetooth

    function setDiscovering(discovering) {
        if (Bluetooth.defaultAdapter?.enabled) Bluetooth.defaultAdapter.discovering = discovering;
    }
    Component.onCompleted: setDiscovering(true)
    Component.onDestruction: setDiscovering(false)
    Connections {
        target: Bluetooth.defaultAdapter
        function onEnabledChanged() {
            root.setDiscovering(true);
        }
    }

    SidebarGroup {
        SidebarRow {
            icon: "bluetooth"
            on: BluetoothStatus.enabled
            enabled: BluetoothStatus.available
            title: Translation.tr("Use Bluetooth")
            onClicked: Bluetooth.defaultAdapter.enabled = !BluetoothStatus.enabled
            StyledSwitch {
                checked: BluetoothStatus.enabled
                onToggled: Bluetooth.defaultAdapter.enabled = checked
            }
        }
    }
    SidebarGroup {
        visible: BluetoothStatus.enabled
        title: Translation.tr("Devices")

        Repeater {
            model: ScriptModel {
                values: BluetoothStatus.friendlyDeviceList
            }
            SidebarRow {
                id: row
                required property BluetoothDevice modelData
                property bool expanded: false
                readonly property bool connected: modelData?.connected ?? false
                readonly property bool paired: modelData?.paired ?? false
                tone: 1
                on: connected
                selected: connected
                icon: Icons.getBluetoothDeviceMaterialSymbol(modelData?.icon || "")
                title: modelData?.name || Translation.tr("Unknown device")
                subtitle: {
                    const status = connected ? Translation.tr("Connected") : paired ? Translation.tr("Paired") : "";
                    return connected && modelData.batteryAvailable ? `${status} · ${Math.round(modelData.battery * 100)}%` : status;
                }
                onClicked: connected ? modelData.disconnect() : modelData.connect()

                SidebarIconButton {
                    colBackground: "transparent"
                    buttonIcon: "more_vert"
                    tooltip: Translation.tr("More")
                    onClicked: row.expanded = !row.expanded
                }
                below: DialogButton {
                    visible: row.expanded
                    Layout.alignment: Qt.AlignRight
                    buttonText: row.paired ? Translation.tr("Forget") : Translation.tr("Always connect")
                    onClicked: {
                        row.expanded = false;
                        row.paired ? row.modelData.forget() : row.modelData.pair();
                    }
                }
            }
        }
    }
}
