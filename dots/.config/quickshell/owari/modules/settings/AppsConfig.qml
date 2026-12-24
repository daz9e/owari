import QtQuick
import qs.services
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Default apps")

    SettingsCard {
        title: Translation.tr("Commands the shell runs")

        SettingsText {
            key: "apps.terminal"
            icon: "terminal"
            title: Translation.tr("Terminal")
            stacked: true
        }
        SettingsText {
            key: "apps.taskManager"
            icon: "monitor_heart"
            title: Translation.tr("Task manager")
            stacked: true
        }
        SettingsText {
            key: "apps.volumeMixer"
            icon: "volume_up"
            title: Translation.tr("Volume mixer")
            stacked: true
        }
        SettingsText {
            key: "apps.network"
            icon: "wifi"
            title: Translation.tr("Wi-Fi settings")
            stacked: true
        }
        SettingsText {
            key: "apps.networkEthernet"
            icon: "settings_ethernet"
            title: Translation.tr("Wired network settings")
            stacked: true
        }
        SettingsText {
            key: "apps.bluetooth"
            icon: "bluetooth"
            title: Translation.tr("Bluetooth settings")
            stacked: true
        }
        SettingsText {
            key: "apps.manageUser"
            icon: "person"
            title: Translation.tr("User settings")
            stacked: true
        }
        SettingsText {
            key: "apps.changePassword"
            icon: "password"
            title: Translation.tr("Change password")
            stacked: true
        }
        SettingsText {
            key: "apps.update"
            icon: "deployed_code_update"
            title: Translation.tr("System update")
            stacked: true
        }
    }
}
