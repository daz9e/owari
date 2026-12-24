import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Sidebars")

    SettingsCard {
        title: Translation.tr("Right sidebar")

        SettingsChoice {
            key: "sidebar.quickToggles.style"
            icon: "action_key"
            title: Translation.tr("Quick toggles")
            options: [
                { value: "android", displayName: Translation.tr("Android") },
                { value: "classic", displayName: Translation.tr("Classic") }
            ]
        }
        SettingsSlider {
            visible: Config.options.sidebar.quickToggles.style === "android"
            key: "sidebar.quickToggles.android.columns"
            icon: "splitscreen_left"
            title: Translation.tr("Columns")
            from: 1
            to: 8
            stepSize: 1
            percent: false
        }
        SettingsSwitch {
            key: "sidebar.keepRightSidebarLoaded"
            icon: "bolt"
            title: Translation.tr("Open faster")
            description: Translation.tr("Keeps it in memory, about 15 MB")
        }
    }

    SettingsCard {
        title: Translation.tr("Sliders")

        SettingsSwitch {
            key: "sidebar.quickSliders.enable"
            icon: "tune"
            title: Translation.tr("Show sliders")
        }
        SettingsSwitch {
            visible: Config.options.sidebar.quickSliders.enable
            key: "sidebar.quickSliders.showBrightness"
            icon: "brightness_6"
            title: Translation.tr("Brightness")
        }
        SettingsSwitch {
            visible: Config.options.sidebar.quickSliders.enable
            key: "sidebar.quickSliders.showVolume"
            icon: "volume_up"
            title: Translation.tr("Volume")
        }
        SettingsSwitch {
            visible: Config.options.sidebar.quickSliders.enable
            key: "sidebar.quickSliders.showMic"
            icon: "mic"
            title: Translation.tr("Microphone")
        }
    }

    SettingsCard {
        title: Translation.tr("Left sidebar")

        SettingsSwitch {
            key: "sidebar.translator.enable"
            icon: "translate"
            title: Translation.tr("Translator")
        }
        SettingsSlider {
            visible: Config.options.sidebar.translator.enable
            key: "sidebar.translator.delay"
            icon: "timer"
            title: Translation.tr("Translate after a pause of")
            from: 100
            to: 2000
            stepSize: 100
            percent: false
            suffix: " ms"
        }
        SettingsSwitch {
            key: "sidebar.ai.textFadeIn"
            icon: "gradient"
            title: Translation.tr("Fade in answers of the AI")
        }
        SettingsSlider {
            visible: Config.options.policies.weeb === 1
            key: "sidebar.booru.limit"
            icon: "image"
            title: Translation.tr("Images per page")
            description: Translation.tr("For the anime tab")
            from: 5
            to: 100
            stepSize: 5
            percent: false
        }
        SettingsText {
            visible: Config.options.policies.weeb === 1
            key: "sidebar.booru.zerochan.username"
            icon: "person"
            title: Translation.tr("Zerochan user name")
            description: Translation.tr("Zerochan asks apps to send it")
        }
    }
}
