import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Time and date")

    // Show formats by example
    function dateOptions(formats) {
        const now = new Date();
        return formats.map(format => ({ value: format, displayName: Qt.locale().toString(now, format) }));
    }

    component MinutesSlider: SettingsSlider {
        from: 60
        to: 3600
        stepSize: 60
        valueText: Translation.tr("%1 min").arg(Math.round((value ?? 0) / 60))
    }

    SettingsCard {
        title: Translation.tr("Clock")

        SettingsDropdown {
            key: "time.format"
            icon: "schedule"
            title: Translation.tr("Time format")
            options: [
                { value: "hh:mm", displayName: Translation.tr("24 hours, 14:30") },
                { value: "h:mm ap", displayName: Translation.tr("12 hours, 2:30 pm") },
                { value: "h:mm AP", displayName: Translation.tr("12 hours, 2:30 PM") }
            ]
        }
        SettingsSwitch {
            key: "time.secondPrecision"
            icon: "pace"
            title: Translation.tr("Update every second")
            description: Translation.tr("For clocks that show seconds. Uses a little more power")
        }
    }

    SettingsCard {
        title: Translation.tr("Date")

        SettingsDropdown {
            key: "time.dateFormat"
            icon: "calendar_today"
            title: Translation.tr("Date with weekday")
            options: root.dateOptions(["ddd, dd/MM", "ddd, MM/dd", "ddd, d MMM", "ddd, MMM d", "dddd, d MMMM"])
        }
        SettingsDropdown {
            key: "time.shortDateFormat"
            icon: "event"
            title: Translation.tr("Short date")
            options: root.dateOptions(["dd/MM", "MM/dd", "dd.MM", "d MMM"])
        }
        SettingsDropdown {
            key: "time.dateWithYearFormat"
            icon: "calendar_month"
            title: Translation.tr("Date with year")
            options: root.dateOptions(["dd/MM/yyyy", "MM/dd/yyyy", "dd.MM.yyyy", "yyyy-MM-dd"])
        }
    }

    SettingsCard {
        title: Translation.tr("Pomodoro timer")

        MinutesSlider {
            key: "time.pomodoro.focus"
            icon: "target"
            title: Translation.tr("Focus")
            to: 7200
            stepSize: 300
            from: 300
        }
        MinutesSlider {
            key: "time.pomodoro.breakTime"
            icon: "coffee"
            title: Translation.tr("Break")
            to: 1800
        }
        MinutesSlider {
            key: "time.pomodoro.longBreak"
            icon: "weekend"
            title: Translation.tr("Long break")
        }
        SettingsSlider {
            key: "time.pomodoro.cyclesBeforeLongBreak"
            icon: "repeat"
            title: Translation.tr("Rounds before a long break")
            from: 1
            to: 10
            stepSize: 1
            percent: false
        }
    }
}
