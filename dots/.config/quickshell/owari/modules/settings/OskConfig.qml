import QtQuick
import qs.services
import qs.modules.settings.components
import "../owari/onScreenKeyboard/layouts.js" as Layouts

SettingsPage {
    id: root
    title: Translation.tr("On-screen keyboard")

    SettingsCard {
        SettingsDropdown {
            key: "osk.layout"
            icon: "language"
            title: Translation.tr("Layout")
            currentValue: Layouts.byName.hasOwnProperty(value) ? value : Layouts.defaultLayout // Like the keyboard does
            options: Object.keys(Layouts.byName).map(name => ({ value: name, displayName: name }))
        }
        SettingsSwitch {
            key: "osk.pinnedOnStartup"
            icon: "keep"
            title: Translation.tr("Keep it open after login")
        }
    }
}
