import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Battery")

    component LevelSlider: SettingsSlider {
        to: 50
        stepSize: 1
        percent: false
        suffix: "%"
    }

    SettingsCard {
        title: Translation.tr("Warnings")

        LevelSlider {
            key: "battery.low"
            icon: "battery_android_3"
            title: Translation.tr("Low battery")
        }
        LevelSlider {
            key: "battery.critical"
            icon: "battery_android_alert"
            title: Translation.tr("Very low battery")
        }
        LevelSlider {
            key: "battery.full"
            icon: "battery_android_full"
            title: Translation.tr("Charged enough")
            description: Translation.tr("Reminds you to unplug the charger")
            from: 50
            to: 101 // Never reached
            valueText: value > 100 ? Translation.tr("Never") : `${value}%`
        }
    }

    SettingsCard {
        title: Translation.tr("Sleep")

        SettingsSwitch {
            key: "battery.automaticSuspend"
            icon: "bedtime"
            title: Translation.tr("Sleep when almost empty")
        }
        LevelSlider {
            visible: Config.options.battery.automaticSuspend
            key: "battery.suspend"
            icon: "battery_android_0"
            title: Translation.tr("Sleep at")
            to: 30
        }
    }
}
