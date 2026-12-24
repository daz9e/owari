import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Notifications")

    SettingsCard {
        SettingsSlider {
            key: "notifications.timeout"
            icon: "timer"
            title: Translation.tr("Hide after")
            description: Translation.tr("Unless the app asks for another time")
            from: 1000
            to: 60000
            stepSize: 1000
            valueText: Translation.tr("%1 s").arg(Number(((value ?? 0) / 1000).toFixed(2)))
        }
        SettingsSwitch {
            key: "notifications.forceMonitor.enable"
            icon: "monitor"
            title: Translation.tr("Always on the same monitor")
        }
        SettingsDropdown {
            visible: Config.options.notifications.forceMonitor.enable
            key: "notifications.forceMonitor.name"
            icon: "desktop_windows"
            title: Translation.tr("Monitor")
            options: Quickshell.screens.map(screen => ({ value: screen.name, displayName: screen.name }))
        }
        SettingsSwitch {
            key: "conflictKiller.autoKillNotificationDaemons"
            icon: "block"
            title: Translation.tr("Close other notification services")
            description: Translation.tr("Without asking, when one of them is in the way")
        }
    }
}
