import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Panels")

    SettingsCard {
        SettingsLink {
            page: "sidebars"
            description: Translation.tr("Quick toggles, sliders and translator")
        }
        SettingsLink {
            page: "corners"
            description: Config.options.sidebar.cornerOpen.enable ? Translation.tr("Open sidebars from screen corners") : Translation.tr("Off")
        }
        SettingsLink {
            page: "notifications"
            description: Translation.tr("Hidden after %1 s").arg(Config.options.notifications.timeout / 1000)
        }
        SettingsLink {
            page: "overlay"
            description: Translation.tr("Widgets above your apps, opened with Super+G")
        }
        SettingsLink {
            page: "cheatsheet"
            description: Translation.tr("How shortcuts are written")
        }
    }

    SettingsCard {
        title: Translation.tr("Volume and brightness pop-up")

        SettingsSlider {
            key: "osd.timeout"
            icon: "timer"
            title: Translation.tr("Visible for")
            from: 200
            to: 5000
            stepSize: 100
            valueText: Translation.tr("%1 s").arg(Number(((value ?? 0) / 1000).toFixed(2)))
        }
    }
}
