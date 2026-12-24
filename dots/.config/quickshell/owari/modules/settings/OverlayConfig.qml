import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Overlay")

    SettingsCard {
        SettingsSwitch {
            key: "overlay.darkenScreen"
            icon: "brightness_4"
            title: Translation.tr("Darken the screen")
        }
        SettingsSwitch {
            key: "overlay.openingZoomAnimation"
            icon: "animation"
            title: Translation.tr("Zoom when opening")
        }
        SettingsSlider {
            key: "overlay.clickthroughOpacity"
            icon: "opacity"
            title: Translation.tr("Opacity of click-through widgets")
            description: Translation.tr("While the overlay is closed")
            from: 0.1
        }
    }

    SettingsCard {
        title: Translation.tr("Crosshair")

        SettingsText {
            key: "crosshair.code"
            icon: "point_scan"
            title: Translation.tr("Crosshair code")
            description: Translation.tr("In the format of Valorant")
            stacked: true
        }
        SettingsRow {
            icon: "edit"
            title: Translation.tr("Crosshair editor")
            description: "vcrdb.net"

            SettingsButton {
                materialIcon: "open_in_new"
                mainText: Translation.tr("Open")
                onClicked: Qt.openUrlExternally(`https://www.vcrdb.net/builder?c=${Config.options.crosshair.code}`)
            }
        }
    }

    SettingsCard {
        title: Translation.tr("Floating image")

        SettingsText {
            key: "overlay.floatingImage.imageSource"
            icon: "image"
            title: Translation.tr("Image")
            description: Translation.tr("Address or path of a file")
            stacked: true
        }
        SettingsSlider {
            key: "overlay.floatingImage.scale"
            icon: "zoom_in"
            title: Translation.tr("Size")
            from: 0.1
            to: 5
            stepSize: 0.1
        }
    }
}
