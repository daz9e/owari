import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("General")

    readonly property var options: Config.options

    // Only links with a summary: each topic has a page of its own
    SettingsCard {
        SettingsLink {
            page: "language"
            description: root.options.language.ui === "auto" ? Translation.tr("Same as the system") : root.options.language.ui
        }
        SettingsLink {
            page: "time"
            description: `${DateTime.time} • ${DateTime.longDate}`
        }
        SettingsLink {
            page: "sound"
            description: root.options.audio.protection.enable ? Translation.tr("Volume limited to %1%").arg(root.options.audio.protection.maxAllowed) : Translation.tr("Volume limit and alert sounds")
        }
        SettingsLink {
            page: "battery"
            description: Translation.tr("Warns at %1%").arg(root.options.battery.low) + (root.options.battery.automaticSuspend ? ` • ${Translation.tr("sleeps at %1%").arg(root.options.battery.suspend)}` : "")
        }
        SettingsLink {
            page: "content"
            description: Translation.tr("What the shell may show, and where to hide it")
        }
    }
}
