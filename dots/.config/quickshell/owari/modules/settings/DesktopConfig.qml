import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Desktop")

    SettingsCard {
        title: Translation.tr("On the desktop")

        SettingsLink {
            page: "clock"
            description: Config.options.background.widgets.clock.enable ? Config.options.background.widgets.clock.showOnlyWhenLocked ? Translation.tr("On the lock screen only") : Translation.tr("On") : Translation.tr("Off")
        }
        SettingsLink {
            page: "weather"
            description: Config.options.background.widgets.weather.enable ? Translation.tr("On") : Translation.tr("Off")
        }
    }

    SettingsCard {
        title: Translation.tr("Wallpaper")

        SettingsLink {
            page: "parallax"
            description: Translation.tr("The wallpaper moves as you switch workspaces")
        }
        SettingsSwitch {
            key: "background.hideWhenFullscreen"
            icon: "fullscreen"
            title: Translation.tr("Hide the wallpaper behind fullscreen windows")
            description: Translation.tr("Saves power")
        }
    }
}
