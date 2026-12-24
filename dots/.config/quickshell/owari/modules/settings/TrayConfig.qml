import QtQuick
import qs.services
import qs.modules.common
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Tray")

    SettingsCard {
        SettingsSwitch {
            key: "tray.monochromeIcons"
            icon: "colors"
            title: Translation.tr("Tint icons")
        }
        SettingsSwitch {
            key: "tray.filterPassive"
            icon: "visibility_off"
            title: Translation.tr("Hide inactive icons")
            description: Translation.tr("Apps mark their icon as inactive when there is nothing to show")
        }
        SettingsSwitch {
            key: "tray.invertPinnedItems"
            icon: "keep"
            title: Translation.tr("Pin new icons")
            description: Translation.tr("Otherwise they go to the menu behind the arrow")
        }
        SettingsList {
            key: "tray.pinnedItems"
            icon: "list"
            title: Translation.tr("Exceptions")
            description: Config.options.tray.invertPinnedItems ? Translation.tr("These go to the menu. Names of apps, separated by commas") : Translation.tr("These stay in the bar. Names of apps, separated by commas")
        }
        SettingsSwitch {
            key: "tray.showItemId"
            icon: "badge"
            title: Translation.tr("Show names for the list above")
            description: Translation.tr("In the tooltip of each icon")
        }
        SettingsSwitch {
            key: "conflictKiller.autoKillTrays"
            icon: "block"
            title: Translation.tr("Close other trays")
            description: Translation.tr("Without asking, when one of them is in the way")
        }
    }
}
