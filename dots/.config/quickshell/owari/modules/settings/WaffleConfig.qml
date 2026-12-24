import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Windows 11 style")

    SettingsCard {
        title: Translation.tr("Taskbar")

        SettingsChoice {
            key: "waffles.bar.bottom"
            icon: "toast"
            title: Translation.tr("Position")
            options: [
                { value: false, displayName: Translation.tr("Top") },
                { value: true, displayName: Translation.tr("Bottom") }
            ]
        }
        SettingsChoice {
            key: "waffles.bar.leftAlignApps"
            icon: "format_align_left"
            title: Translation.tr("Apps")
            options: [
                { value: true, displayName: Translation.tr("Left") },
                { value: false, displayName: Translation.tr("Center") }
            ]
        }
    }

    SettingsCard {
        title: Translation.tr("Smoother than the original")

        SettingsSwitch {
            key: "waffles.tweaks.smootherMenuAnimations"
            icon: "animation"
            title: Translation.tr("Menu animations")
        }
        SettingsSwitch {
            key: "waffles.tweaks.smootherSearchBar"
            icon: "search"
            title: Translation.tr("Search field")
        }
        SettingsSwitch {
            key: "waffles.tweaks.switchHandlePositionFix"
            icon: "toggle_on"
            title: Translation.tr("Position of switch handles")
        }
    }

    SettingsCard {
        title: Translation.tr("Panels")

        SettingsList {
            key: "waffles.actionCenter.toggles"
            icon: "action_key"
            title: Translation.tr("Quick toggles")
            description: Translation.tr("Separated by commas, in this order")
        }
        SettingsSwitch {
            key: "waffles.calendar.force2CharDayOfWeek"
            icon: "calendar_month"
            title: Translation.tr("Two letters for weekdays")
        }
        SettingsText {
            key: "calendar.locale"
            icon: "language"
            title: Translation.tr("Calendar language")
            description: Translation.tr("Language code, like en-GB. Also decides the first day of the week")
            fieldWidth: 110
        }
    }

    SettingsCard {
        title: Translation.tr("Updates (Arch Linux)")

        SettingsSwitch {
            key: "updates.enableCheck"
            icon: "deployed_code_update"
            title: Translation.tr("Check for updates")
        }
        SettingsSlider {
            visible: Config.options.updates.enableCheck
            key: "updates.checkInterval"
            icon: "update"
            title: Translation.tr("Check every")
            from: 30
            to: 1440
            stepSize: 30
            valueText: Translation.tr("%1 min").arg(value)
        }
        SettingsSlider {
            visible: Config.options.updates.enableCheck
            key: "updates.adviseUpdateThreshold"
            icon: "notifications"
            title: Translation.tr("Remind from")
            from: 5
            to: 500
            stepSize: 5
            valueText: Translation.tr("%1 packages").arg(value)
        }
        SettingsSlider {
            visible: Config.options.updates.enableCheck
            key: "updates.stronglyAdviseUpdateThreshold"
            icon: "warning"
            title: Translation.tr("Warn from")
            from: 5
            to: 1000
            stepSize: 5
            valueText: Translation.tr("%1 packages").arg(value)
        }
    }
}
