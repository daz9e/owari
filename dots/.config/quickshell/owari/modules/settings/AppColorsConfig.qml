import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("App colors")

    readonly property var theming: Config.options.appearance.wallpaperTheming
    readonly property bool terminalThemed: theming.enableAppsAndShell && theming.enableTerminal

    SettingsCard {
        title: Translation.tr("Apply the palette to")

        SettingsSwitch {
            key: "appearance.wallpaperTheming.enableAppsAndShell"
            icon: "hardware"
            title: Translation.tr("Shell & utilities")
        }
        SettingsSwitch {
            enabled: root.theming.enableAppsAndShell
            key: "appearance.wallpaperTheming.enableQtApps"
            icon: "tv_options_input_settings"
            title: Translation.tr("Qt apps")
        }
        SettingsSwitch {
            enabled: root.theming.enableAppsAndShell
            key: "appearance.wallpaperTheming.enableTerminal"
            icon: "terminal"
            title: Translation.tr("Terminal")
        }
    }

    SettingsCard {
        title: Translation.tr("Terminal")
        enabled: root.terminalThemed

        SettingsSwitch {
            key: "appearance.wallpaperTheming.terminalGenerationProps.forceDarkMode"
            icon: "dark_mode"
            title: Translation.tr("Always dark")
            description: Translation.tr("Even when the theme is light")
        }
        SettingsSlider {
            key: "appearance.wallpaperTheming.terminalGenerationProps.harmony"
            icon: "invert_colors"
            title: Translation.tr("Harmony")
            description: Translation.tr("How far terminal colors shift towards the accent color")
        }
        SettingsSlider {
            key: "appearance.wallpaperTheming.terminalGenerationProps.harmonizeThreshold"
            icon: "gradient"
            title: Translation.tr("Harmonize threshold")
            description: Translation.tr("The largest shift allowed")
            to: 180
            stepSize: 1
            percent: false
            suffix: "°"
        }
        SettingsSlider {
            key: "appearance.wallpaperTheming.terminalGenerationProps.termFgBoost"
            icon: "format_color_text"
            title: Translation.tr("Foreground boost")
            description: Translation.tr("Makes text stand out more from the background")
        }
    }

    SettingsCard {
        SettingsRow {
            icon: "refresh"
            title: Translation.tr("Apply now")
            description: Translation.tr("Otherwise changes show up with the next wallpaper or theme change")

            SettingsButton {
                materialIcon: "format_paint"
                mainText: Translation.tr("Apply")
                onClicked: Quickshell.execDetached([Directories.wallpaperSwitchScriptPath, "--noswitch"])
            }
        }
    }
}
