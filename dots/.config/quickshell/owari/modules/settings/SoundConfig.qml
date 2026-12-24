import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Sound")

    SettingsCard {
        title: Translation.tr("Hearing protection")

        SettingsSwitch {
            key: "audio.protection.enable"
            icon: "hearing"
            title: Translation.tr("Limit the volume")
            description: Translation.tr("Also blocks sudden jumps in volume")
        }
        SettingsSlider {
            visible: Config.options.audio.protection.enable
            key: "audio.protection.maxAllowed"
            icon: "vertical_align_top"
            title: Translation.tr("Loudest volume")
            to: 153 // Like pavucontrol
            stepSize: 1
            percent: false
            suffix: "%"
        }
        SettingsSlider {
            visible: Config.options.audio.protection.enable
            key: "audio.protection.maxAllowedIncrease"
            icon: "arrow_warm_up"
            title: Translation.tr("Largest jump at once")
            to: 100
            stepSize: 1
            percent: false
            suffix: "%"
        }
    }

    SettingsCard {
        title: Translation.tr("Play a sound for")

        SettingsSwitch {
            key: "sounds.battery"
            icon: "battery_android_full"
            title: Translation.tr("Battery warnings")
        }
        SettingsSwitch {
            key: "sounds.pomodoro"
            icon: "av_timer"
            title: Translation.tr("Pomodoro timer")
        }
        SettingsText {
            key: "sounds.theme"
            icon: "library_music"
            title: Translation.tr("Sound theme")
            description: Translation.tr("Name of a folder in /usr/share/sounds")
        }
    }
}
