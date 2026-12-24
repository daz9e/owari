import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Weather")

    SettingsCard {
        title: Translation.tr("Show it")

        SettingsSwitch {
            key: "bar.weather.enable"
            icon: "toast"
            title: Translation.tr("In the bar")
        }
        SettingsSwitch {
            key: "background.widgets.weather.enable"
            icon: "desktop_windows"
            title: Translation.tr("On the desktop")
        }
        SettingsDropdown {
            visible: Config.options.background.widgets.weather.enable
            key: "background.widgets.weather.placementStrategy"
            icon: "drag_pan"
            title: Translation.tr("Place on the desktop")
            options: [
                { value: "free", displayName: Translation.tr("Where I drag it") },
                { value: "leastBusy", displayName: Translation.tr("Calm spot") },
                { value: "mostBusy", displayName: Translation.tr("Busy spot") }
            ]
        }
    }

    SettingsCard {
        title: Translation.tr("Forecast")

        SettingsSwitch {
            key: "bar.weather.enableGPS"
            icon: "my_location"
            title: Translation.tr("Find my location")
        }
        SettingsText {
            visible: !Config.options.bar.weather.enableGPS
            key: "bar.weather.city"
            icon: "location_city"
            title: Translation.tr("City")
        }
        SettingsChoice {
            key: "bar.weather.useUSCS"
            icon: "thermometer"
            title: Translation.tr("Units")
            options: [
                { value: false, displayName: " °C " },
                { value: true, displayName: " °F " }
            ]
        }
        SettingsSlider {
            key: "bar.weather.fetchInterval"
            icon: "update"
            title: Translation.tr("Refresh every")
            from: 5
            to: 60
            stepSize: 5
            valueText: Translation.tr("%1 min").arg(value)
        }
    }
}
