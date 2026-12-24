import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Content")

    readonly property var hiding: Config.options.workSafety.enable

    SettingsCard {
        title: Translation.tr("Features")

        SettingsDropdown {
            key: "policies.weeb"
            icon: "bookmark_heart"
            title: Translation.tr("Anime content")
            description: Translation.tr("Image search in the left sidebar and random wallpapers")
            options: [
                { value: 0, displayName: Translation.tr("Off") },
                { value: 1, displayName: Translation.tr("On") },
                { value: 2, displayName: Translation.tr("On, but kept out of sight") }
            ]
        }
    }

    SettingsCard {
        title: Translation.tr("Hide in public places")

        SettingsSwitch {
            key: "workSafety.enable.wallpaper"
            icon: "wallpaper"
            title: Translation.tr("Questionable wallpapers")
        }
        SettingsSwitch {
            key: "workSafety.enable.clipboard"
            icon: "assignment"
            title: Translation.tr("Questionable images in the clipboard history")
        }
        SettingsList {
            visible: root.hiding.wallpaper || root.hiding.clipboard
            key: "workSafety.triggerCondition.networkNameKeywords"
            icon: "wifi"
            title: Translation.tr("Public networks")
            description: Translation.tr("Wi-Fi with one of these words in its name counts as a public place")
        }
        SettingsList {
            visible: root.hiding.wallpaper
            key: "workSafety.triggerCondition.fileKeywords"
            icon: "image"
            title: Translation.tr("Words in wallpaper file names")
        }
        SettingsList {
            visible: root.hiding.clipboard
            key: "workSafety.triggerCondition.linkKeywords"
            icon: "link"
            title: Translation.tr("Words in links")
        }
    }
}
