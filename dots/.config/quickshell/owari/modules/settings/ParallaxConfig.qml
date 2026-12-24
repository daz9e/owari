import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Wallpaper motion")

    SettingsCard {
        title: Translation.tr("Move the wallpaper")

        SettingsSwitch {
            key: "background.parallax.enableWorkspace"
            icon: "workspaces"
            title: Translation.tr("When switching workspaces")
        }
        SettingsSwitch {
            key: "background.parallax.enableSidebar"
            icon: "side_navigation"
            title: Translation.tr("When opening sidebars")
        }
    }

    SettingsCard {
        title: Translation.tr("Motion")

        SettingsSlider {
            key: "background.parallax.workspaceZoom"
            icon: "loupe"
            title: Translation.tr("Wallpaper zoom")
            description: Translation.tr("A larger wallpaper has more room to move")
            from: 1
            to: 1.5
        }
        SettingsSlider {
            key: "background.parallax.widgetsFactor"
            icon: "layers"
            title: Translation.tr("Widget motion")
            description: Translation.tr("How much widgets move compared to the wallpaper")
            from: 0
            to: 3
            stepSize: 0.1
        }
        SettingsSwitch {
            key: "background.parallax.vertical"
            icon: "swap_vert"
            title: Translation.tr("Move up and down")
            description: Translation.tr("Instead of sideways, when switching workspaces")
        }
        SettingsSwitch {
            visible: !Config.options.background.parallax.vertical
            key: "background.parallax.autoVertical"
            icon: "crop_portrait"
            title: Translation.tr("Up and down for tall wallpapers")
        }
    }
}
