import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Desktop clock")

    readonly property var clock: Config.options.background.widgets.clock

    function uses(style) {
        return clock.styleLocked === style || (!clock.showOnlyWhenLocked && clock.style === style);
    }

    SettingsCard {
        SettingsSwitch {
            key: "background.widgets.clock.enable"
            icon: "check_circle"
            title: Translation.tr("Show the clock")
        }
        SettingsSwitch {
            visible: root.clock.enable
            key: "background.widgets.clock.showOnlyWhenLocked"
            icon: "lock_clock"
            title: Translation.tr("Only on the lock screen")
        }
        SettingsDropdown {
            visible: root.clock.enable
            key: "background.widgets.clock.placementStrategy"
            icon: "drag_pan"
            title: Translation.tr("Place")
            options: [
                { value: "free", displayName: Translation.tr("Where I drag it") },
                { value: "leastBusy", displayName: Translation.tr("Calm spot") },
                { value: "mostBusy", displayName: Translation.tr("Busy spot") }
            ]
        }
    }

    SettingsCard {
        visible: root.clock.enable
        title: Translation.tr("Style")

        SettingsChoice {
            visible: !root.clock.showOnlyWhenLocked
            key: "background.widgets.clock.style"
            icon: "desktop_windows"
            title: Translation.tr("On the desktop")
            options: [
                { value: "digital", displayName: Translation.tr("Digital") },
                { value: "cookie", displayName: Translation.tr("Analog") }
            ]
        }
        SettingsChoice {
            key: "background.widgets.clock.styleLocked"
            icon: "lock"
            title: Translation.tr("On the lock screen")
            options: [
                { value: "digital", displayName: Translation.tr("Digital") },
                { value: "cookie", displayName: Translation.tr("Analog") }
            ]
        }
        SettingsLink {
            visible: root.uses("digital")
            page: "clockDigital"
            description: Translation.tr("Font, size and date")
        }
        SettingsLink {
            visible: root.uses("cookie")
            page: "clockAnalog"
            description: Translation.tr("Dial, hands and shape")
        }
    }

    SettingsCard {
        visible: root.clock.enable
        title: Translation.tr("Quote")

        SettingsSwitch {
            key: "background.widgets.clock.quote.enable"
            icon: "format_quote"
            title: Translation.tr("Show a quote under the clock")
        }
        SettingsTextArea {
            visible: root.clock.quote.enable
            key: "background.widgets.clock.quote.text"
            icon: "edit"
            title: Translation.tr("Text")
        }
    }
}
