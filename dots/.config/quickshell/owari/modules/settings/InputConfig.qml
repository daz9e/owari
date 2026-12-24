import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Input and screenshots")

    SettingsCard {
        title: Translation.tr("Scrolling in the shell")

        SettingsSwitch {
            key: "interactions.scrolling.fasterTouchpadScroll"
            icon: "swipe_vertical"
            title: Translation.tr("Faster scrolling")
            description: Translation.tr("Turn on if lists of the shell scroll too slowly")
            keywords: "touchpad mouse wheel speed"
        }
        SettingsSlider {
            visible: Config.options.interactions.scrolling.fasterTouchpadScroll
            key: "interactions.scrolling.touchpadScrollFactor"
            icon: "trackpad_input"
            title: Translation.tr("Touchpad speed")
            from: 50
            to: 1500
            stepSize: 50
            percent: false
        }
        SettingsSlider {
            visible: Config.options.interactions.scrolling.fasterTouchpadScroll
            key: "interactions.scrolling.mouseScrollFactor"
            icon: "mouse"
            title: Translation.tr("Mouse wheel speed")
            from: 20
            to: 500
            stepSize: 10
            percent: false
        }
        SettingsSlider {
            visible: Config.options.interactions.scrolling.fasterTouchpadScroll
            key: "interactions.scrolling.mouseScrollDeltaThreshold"
            icon: "rule"
            title: Translation.tr("What counts as a mouse wheel")
            description: Translation.tr("Raise it if the touchpad jumps, lower it if the wheel is slow")
            from: 10
            to: 240
            stepSize: 10
            percent: false
        }
    }

    SettingsCard {
        SettingsLink {
            page: "screenshots"
            description: Translation.tr("Selection, saving and recording")
        }
        SettingsLink {
            page: "osk"
            description: Translation.tr("Layout and visibility")
        }
    }
}
