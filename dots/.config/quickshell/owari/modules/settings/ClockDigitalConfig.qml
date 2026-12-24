import QtQuick
import qs.services
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Digital clock")

    SettingsCard {
        title: Translation.tr("Layout")

        SettingsSwitch {
            key: "background.widgets.clock.digital.vertical"
            icon: "vertical_distribute"
            title: Translation.tr("Hours above minutes")
        }
        SettingsSwitch {
            key: "background.widgets.clock.digital.showDate"
            icon: "date_range"
            title: Translation.tr("Show the date")
        }
        SettingsSwitch {
            key: "background.widgets.clock.digital.adaptiveAlignment"
            icon: "activity_zone"
            title: Translation.tr("Align to the side of the screen")
            description: Translation.tr("Date and quote go left, center or right, depending on where the clock is")
        }
        SettingsSwitch {
            key: "background.widgets.clock.digital.animateChange"
            icon: "animation"
            title: Translation.tr("Animate changes")
        }
    }

    SettingsCard {
        title: Translation.tr("Font")

        SettingsText {
            key: "background.widgets.clock.digital.font.family"
            icon: "text_format"
            title: Translation.tr("Font")
        }
        SettingsSlider {
            key: "background.widgets.clock.digital.font.size"
            icon: "format_size"
            title: Translation.tr("Size")
            from: 50
            to: 700
            stepSize: 1
            percent: false
            suffix: " px"
        }
        SettingsSlider {
            key: "background.widgets.clock.digital.font.weight"
            icon: "format_bold"
            title: Translation.tr("Weight")
            from: 1
            to: 1000
            stepSize: 1
            percent: false
        }
        SettingsSlider {
            key: "background.widgets.clock.digital.font.width"
            icon: "fit_width"
            title: Translation.tr("Width")
            description: Translation.tr("Only for some fonts, like Google Sans Flex")
            from: 25
            to: 125
            stepSize: 1
            percent: false
            suffix: "%"
        }
        SettingsSlider {
            key: "background.widgets.clock.digital.font.roundness"
            icon: "line_curve"
            title: Translation.tr("Roundness")
            description: Translation.tr("Only for some fonts, like Google Sans Flex")
            from: 0
            to: 100
            stepSize: 1
            percent: false
            suffix: "%"
        }
    }
}
