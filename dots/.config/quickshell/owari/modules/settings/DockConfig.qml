import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Dock")

    SettingsCard {
        SettingsSwitch {
            key: "dock.enable"
            icon: "check_circle"
            title: Translation.tr("Show the dock")
        }
    }

    SettingsCard {
        visible: Config.options.dock.enable
        title: Translation.tr("Behavior")

        SettingsSwitch {
            key: "dock.pinnedOnStartup"
            icon: "keep"
            title: Translation.tr("Always visible after login")
        }
        SettingsSwitch {
            key: "dock.hoverToReveal"
            icon: "highlight_mouse_cursor"
            title: Translation.tr("Reveal at the screen edge")
            description: Translation.tr("Otherwise only on an empty workspace")
        }
        SettingsSlider {
            visible: Config.options.dock.hoverToReveal
            key: "dock.hoverRegionHeight"
            icon: "height"
            title: Translation.tr("Edge that reveals it")
            from: 1
            to: 30
            stepSize: 1
            percent: false
            suffix: " px"
        }
    }

    SettingsCard {
        visible: Config.options.dock.enable
        title: Translation.tr("Look")

        SettingsSlider {
            key: "dock.height"
            icon: "expand"
            title: Translation.tr("Height")
            from: 40
            to: 120
            stepSize: 1
            percent: false
            suffix: " px"
        }
        SettingsSwitch {
            key: "dock.monochromeIcons"
            icon: "colors"
            title: Translation.tr("Tint app icons")
        }
    }

    SettingsCard {
        visible: Config.options.dock.enable
        title: Translation.tr("Apps")

        SettingsList {
            key: "dock.pinnedApps"
            icon: "push_pin"
            title: Translation.tr("Pinned apps")
            description: Translation.tr("App IDs, separated by commas")
        }
        SettingsList {
            key: "dock.ignoredAppRegexes"
            icon: "block"
            title: Translation.tr("Never show")
            description: Translation.tr("Regular expressions for app IDs, separated by commas")
        }
    }
}
