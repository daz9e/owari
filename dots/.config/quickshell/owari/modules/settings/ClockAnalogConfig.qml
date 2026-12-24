import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Analog clock")

    readonly property var cookie: Config.options.background.widgets.clock.cookie

    SettingsCard {
        title: Translation.tr("Dial")

        SettingsDropdown {
            key: "background.widgets.clock.cookie.dialNumberStyle"
            icon: "radio_button_checked"
            title: Translation.tr("Marks")
            onEdited: newValue => {
                // These do not go together
                if (newValue !== "dots" && newValue !== "full") Config.options.background.widgets.clock.cookie.hourMarks = false;
                if (newValue === "numbers") Config.options.background.widgets.clock.cookie.timeIndicators = false;
            }
            options: [
                { value: "none", displayName: Translation.tr("None") },
                { value: "dots", displayName: Translation.tr("Dots") },
                { value: "full", displayName: Translation.tr("Lines") },
                { value: "numbers", displayName: Translation.tr("Numbers") }
            ]
        }
        SettingsSwitch {
            visible: ["dots", "full"].includes(root.cookie.dialNumberStyle)
            key: "background.widgets.clock.cookie.hourMarks"
            icon: "brightness_7"
            title: Translation.tr("Hour marks")
        }
        SettingsSwitch {
            visible: root.cookie.dialNumberStyle !== "numbers"
            key: "background.widgets.clock.cookie.timeIndicators"
            icon: "timer_10"
            title: Translation.tr("Digits in the middle")
        }
        SettingsDropdown {
            key: "background.widgets.clock.cookie.dateStyle"
            icon: "event"
            title: Translation.tr("Date")
            options: [
                { value: "hide", displayName: Translation.tr("Hidden") },
                { value: "bubble", displayName: Translation.tr("Bubble") },
                { value: "border", displayName: Translation.tr("Along the edge") },
                { value: "rect", displayName: Translation.tr("Rectangle") }
            ]
        }
    }

    SettingsCard {
        title: Translation.tr("Hands")

        SettingsDropdown {
            key: "background.widgets.clock.cookie.hourHandStyle"
            icon: "radio"
            title: Translation.tr("Hour hand")
            options: [
                { value: "hide", displayName: Translation.tr("Hidden") },
                { value: "classic", displayName: Translation.tr("Classic") },
                { value: "hollow", displayName: Translation.tr("Hollow") },
                { value: "fill", displayName: Translation.tr("Filled") }
            ]
        }
        SettingsDropdown {
            key: "background.widgets.clock.cookie.minuteHandStyle"
            icon: "line_end"
            title: Translation.tr("Minute hand")
            options: [
                { value: "hide", displayName: Translation.tr("Hidden") },
                { value: "classic", displayName: Translation.tr("Classic") },
                { value: "thin", displayName: Translation.tr("Thin") },
                { value: "medium", displayName: Translation.tr("Medium") },
                { value: "bold", displayName: Translation.tr("Bold") }
            ]
        }
        SettingsDropdown {
            key: "background.widgets.clock.cookie.secondHandStyle"
            icon: "pace"
            title: Translation.tr("Second hand")
            description: Translation.tr("Shown when clocks update every second, see Time and date")
            options: [
                { value: "hide", displayName: Translation.tr("Hidden") },
                { value: "classic", displayName: Translation.tr("Classic") },
                { value: "line", displayName: Translation.tr("Line") },
                { value: "dot", displayName: Translation.tr("Dot") }
            ]
        }
    }

    SettingsCard {
        title: Translation.tr("Shape")

        SettingsSlider {
            key: "background.widgets.clock.cookie.sides"
            icon: "add_triangle"
            title: Translation.tr("Sides")
            from: 0
            to: 40
            stepSize: 1
            percent: false
        }
        SettingsSwitch {
            key: "background.widgets.clock.cookie.useSineCookie"
            icon: "airwave"
            title: Translation.tr("Softer waves")
            description: Translation.tr("The shape changes less smoothly")
        }
        SettingsSwitch {
            key: "background.widgets.clock.cookie.constantlyRotate"
            icon: "autoplay"
            title: Translation.tr("Always rotate")
            description: Translation.tr("Needs a lot of graphics power, about half of a weak GPU")
        }
        SettingsSwitch {
            key: "background.widgets.clock.cookie.aiStyling"
            icon: "wand_stars"
            title: Translation.tr("Let Gemini choose the style")
            description: Translation.tr("Sends a small copy of the wallpaper to Google. Needs a Gemini API key")
        }
    }
}
