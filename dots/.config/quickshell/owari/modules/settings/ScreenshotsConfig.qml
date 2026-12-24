import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Screenshots")

    SettingsCard {
        title: Translation.tr("Saving")

        SettingsText {
            key: "screenSnip.savePath"
            icon: "folder"
            title: Translation.tr("Folder for screenshots")
            description: Translation.tr("Leave empty to only copy them")
            stacked: true
        }
        SettingsText {
            key: "screenRecord.savePath"
            icon: "video_library"
            title: Translation.tr("Folder for recordings")
            stacked: true
        }
        SettingsChoice {
            key: "regionSelector.annotation.useSatty"
            icon: "draw"
            title: Translation.tr("Draw on screenshots with")
            options: [
                { value: false, displayName: "Swappy" },
                { value: true, displayName: "Satty" }
            ]
        }
    }

    SettingsCard {
        title: Translation.tr("Suggest areas to select")

        SettingsSwitch {
            key: "regionSelector.targetRegions.windows"
            icon: "select_window"
            title: Translation.tr("Windows")
        }
        SettingsSwitch {
            key: "regionSelector.targetRegions.layers"
            icon: "right_panel_open"
            title: Translation.tr("Panels")
        }
        SettingsSwitch {
            key: "regionSelector.targetRegions.content"
            icon: "image"
            title: Translation.tr("Images and other content")
            description: Translation.tr("Found on this computer, without AI. Not always exact")
        }
        SettingsSwitch {
            key: "regionSelector.targetRegions.showLabel"
            icon: "label"
            title: Translation.tr("Show names of areas")
        }
        SettingsSlider {
            key: "regionSelector.targetRegions.opacity"
            icon: "opacity"
            title: Translation.tr("Opacity of areas")
        }
        SettingsSlider {
            key: "regionSelector.targetRegions.selectionPadding"
            icon: "padding"
            title: Translation.tr("Space around the selected area")
            from: 0
            to: 30
            stepSize: 1
            percent: false
            suffix: " px"
        }
    }

    SettingsCard {
        title: Translation.tr("Selecting")

        SettingsSwitch {
            key: "regionSelector.rect.showAimLines"
            icon: "point_scan"
            title: Translation.tr("Lines through the pointer")
        }
        SettingsChoice {
            key: "search.imageSearch.useCircleSelection"
            icon: "image_search"
            title: Translation.tr("Search by image with")
            options: [
                { value: false, displayName: Translation.tr("Rectangle") },
                { value: true, displayName: Translation.tr("Circle") }
            ]
        }
        SettingsSlider {
            visible: Config.options.search.imageSearch.useCircleSelection
            key: "regionSelector.circle.strokeWidth"
            icon: "line_weight"
            title: Translation.tr("Circle line width")
            from: 1
            to: 20
            stepSize: 1
            percent: false
            suffix: " px"
        }
        SettingsSlider {
            visible: Config.options.search.imageSearch.useCircleSelection
            key: "regionSelector.circle.padding"
            icon: "padding"
            title: Translation.tr("Space around the circle")
            from: 0
            to: 100
            stepSize: 5
            percent: false
            suffix: " px"
        }
    }
}
