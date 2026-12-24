import QtQuick
import qs.services
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Search prefixes")

    SettingsCard {
        SettingsText {
            key: "search.prefix.app"
            icon: "apps"
            title: Translation.tr("Apps")
            fieldWidth: 80
        }
        SettingsText {
            key: "search.prefix.action"
            icon: "bolt"
            title: Translation.tr("Actions")
            fieldWidth: 80
        }
        SettingsText {
            key: "search.prefix.clipboard"
            icon: "content_paste"
            title: Translation.tr("Clipboard history")
            fieldWidth: 80
        }
        SettingsText {
            key: "search.prefix.emojis"
            icon: "emoji_emotions"
            title: Translation.tr("Emojis")
            fieldWidth: 80
        }
        SettingsText {
            key: "search.prefix.math"
            icon: "calculate"
            title: Translation.tr("Math")
            fieldWidth: 80
        }
        SettingsText {
            key: "search.prefix.shellCommand"
            icon: "terminal"
            title: Translation.tr("Commands")
            fieldWidth: 80
        }
        SettingsText {
            key: "search.prefix.webSearch"
            icon: "travel_explore"
            title: Translation.tr("Web search")
            fieldWidth: 80
        }
    }
}
