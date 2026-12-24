import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Display and lock")

    SettingsCard {
        title: Translation.tr("Night light")

        SettingsSwitch {
            key: "light.night.automatic"
            icon: "routine"
            title: Translation.tr("Turn on by schedule")
        }
        SettingsText {
            visible: Config.options.light.night.automatic
            key: "light.night.from"
            icon: "bedtime"
            title: Translation.tr("From")
            validator: RegularExpressionValidator { regularExpression: /([01][0-9]|2[0-3]):[0-5][0-9]/ }
            fieldWidth: 90
        }
        SettingsText {
            visible: Config.options.light.night.automatic
            key: "light.night.to"
            icon: "sunny"
            title: Translation.tr("To")
            validator: RegularExpressionValidator { regularExpression: /([01][0-9]|2[0-3]):[0-5][0-9]/ }
            fieldWidth: 90
        }
        SettingsSlider {
            key: "light.night.colorTemperature"
            icon: "thermostat"
            title: Translation.tr("Warmth")
            description: Translation.tr("Lower is warmer")
            from: 1200
            to: 6500
            stepSize: 100
            percent: false
            suffix: " K"
        }
    }

    SettingsCard {
        title: Translation.tr("Brightness")

        SettingsSwitch {
            key: "light.antiFlashbang.enable"
            icon: "flash_off"
            title: Translation.tr("Dim bright windows")
            description: Translation.tr("Experimental, for the dark theme. Changes the brightness when a bright window or workspace appears")
        }
    }

    SettingsCard {
        title: Translation.tr("Lock")

        SettingsLink {
            page: "lock"
            description: Translation.tr("Look and security")
        }
    }
}
