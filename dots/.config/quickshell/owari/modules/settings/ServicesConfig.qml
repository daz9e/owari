import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("AI and services")

    SettingsCard {
        SettingsLink {
            page: "dictation"
            description: Config.options.dictation.enable ? Translation.tr("On") : Translation.tr("Off")
        }
        SettingsLink {
            page: "assistant"
            description: Translation.tr("Prompt and tools")
        }
    }

    SettingsCard {
        title: Translation.tr("Song recognition")

        SettingsSlider {
            key: "musicRecognition.timeout"
            icon: "timer_off"
            title: Translation.tr("Give up after")
            from: 10
            to: 100
            stepSize: 2
            percent: false
            suffix: " s"
        }
        SettingsSlider {
            key: "musicRecognition.interval"
            icon: "update"
            title: Translation.tr("Check every")
            from: 2
            to: 10
            stepSize: 1
            percent: false
            suffix: " s"
        }
    }

    SettingsCard {
        title: Translation.tr("Network")

        SettingsTextArea {
            key: "networking.userAgent"
            icon: "cell_tower"
            title: Translation.tr("Browser name sent to websites")
            description: Translation.tr("Some services refuse to answer without one (user agent)")
        }
    }
}
