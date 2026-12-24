import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Screen corners")

    readonly property var corner: Config.options.sidebar.cornerOpen

    SettingsCard {
        SettingsLink {
            visible: Config.options.appearance.fakeScreenRounding === 0
            page: "appearance"
            icon: "warning"
            title: Translation.tr("Round screen corners are off")
            description: Translation.tr("Corners only work together with them, turn them on in Appearance")
        }
        SettingsSwitch {
            key: "sidebar.cornerOpen.enable"
            icon: "check_circle"
            title: Translation.tr("Open sidebars from corners")
        }
    }

    SettingsCard {
        visible: root.corner.enable
        title: Translation.tr("Opening")

        SettingsSwitch {
            key: "sidebar.cornerOpen.clickless"
            icon: "highlight_mouse_cursor"
            title: Translation.tr("Without a click")
            description: Translation.tr("Pointing at the corner is enough")
        }
        SettingsSwitch {
            visible: !root.corner.clickless
            key: "sidebar.cornerOpen.clicklessCornerEnd"
            icon: "north_west"
            title: Translation.tr("Without a click at the very end")
            description: Translation.tr("The rest of the corner still needs one")
        }
        SettingsSlider {
            visible: !root.corner.clickless && root.corner.clicklessCornerEnd
            key: "sidebar.cornerOpen.clicklessCornerVerticalOffset"
            icon: "arrow_cool_down"
            title: Translation.tr("Offset from the edge")
            description: Translation.tr("Above 0, moving along the top edge does not open sidebars, moving along the side does")
            from: 0
            to: 20
            stepSize: 1
            percent: false
            suffix: " px"
        }
        SettingsSwitch {
            key: "sidebar.cornerOpen.valueScroll"
            icon: "unfold_more"
            title: Translation.tr("Scroll for brightness and volume")
        }
    }

    SettingsCard {
        visible: root.corner.enable
        title: Translation.tr("Area")

        SettingsChoice {
            key: "sidebar.cornerOpen.bottom"
            icon: "swap_vert"
            title: Translation.tr("Corners")
            options: [
                { value: false, displayName: Translation.tr("Top") },
                { value: true, displayName: Translation.tr("Bottom") }
            ]
        }
        SettingsSlider {
            key: "sidebar.cornerOpen.cornerRegionWidth"
            icon: "arrow_range"
            title: Translation.tr("Width")
            from: 1
            to: 300
            stepSize: 1
            percent: false
            suffix: " px"
        }
        SettingsSlider {
            key: "sidebar.cornerOpen.cornerRegionHeight"
            icon: "height"
            title: Translation.tr("Height")
            from: 1
            to: 300
            stepSize: 1
            percent: false
            suffix: " px"
        }
        SettingsSwitch {
            key: "sidebar.cornerOpen.visualize"
            icon: "visibility"
            title: Translation.tr("Show the area")
            description: Translation.tr("To see what you are changing")
        }
    }
}
