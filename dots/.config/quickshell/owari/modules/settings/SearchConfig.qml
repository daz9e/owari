import QtQuick
import qs.services
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Search and apps")

    SettingsCard {
        title: Translation.tr("Search")

        SettingsSwitch {
            key: "search.prefix.showDefaultActionsWithoutPrefix"
            icon: "list"
            title: Translation.tr("Always offer other actions")
            description: Translation.tr("Math, commands and web search, without typing their prefix")
        }
        SettingsSwitch {
            key: "search.sloppy"
            icon: "spellcheck"
            title: Translation.tr("Forgive typos")
            description: Translation.tr("Finds more with typos, but may miss abbreviations like GIMP")
        }
        SettingsSlider {
            key: "search.nonAppResultDelay"
            icon: "timer"
            title: Translation.tr("Delay for other results")
            description: Translation.tr("Raise it if typing lags")
            from: 0
            to: 500
            stepSize: 10
            percent: false
            suffix: " ms"
        }
        SettingsLink {
            page: "prefixes"
            description: Translation.tr("Characters that narrow down the search")
        }
    }

    SettingsCard {
        title: Translation.tr("Web")

        SettingsDropdown {
            key: "search.engineBaseUrl"
            icon: "travel_explore"
            title: Translation.tr("Search engine")
            options: [
                { value: "https://www.google.com/search?q=", displayName: "Google" },
                { value: "https://duckduckgo.com/?q=", displayName: "DuckDuckGo" },
                { value: "https://www.bing.com/search?q=", displayName: "Bing" },
                { value: "https://search.brave.com/search?q=", displayName: "Brave" },
                { value: "https://yandex.com/search/?text=", displayName: "Yandex" }
            ]
        }
        SettingsText {
            key: "search.engineBaseUrl"
            icon: "link"
            title: Translation.tr("Search address")
            description: Translation.tr("Any engine works, the query goes at the end")
            stacked: true
        }
        SettingsText {
            key: "search.imageSearch.imageSearchEngineBaseUrl"
            icon: "image_search"
            title: Translation.tr("Image search address")
            description: Translation.tr("Services other than Google Lens do not work at the moment")
            stacked: true
        }
        SettingsList {
            key: "search.excludedSites"
            icon: "block"
            title: Translation.tr("Leave out these sites")
        }
    }

    SettingsCard {
        title: Translation.tr("Apps")

        SettingsList {
            key: "launcher.pinnedApps"
            icon: "push_pin"
            title: Translation.tr("Pinned apps")
            description: Translation.tr("App IDs, separated by commas")
        }
        SettingsLink {
            page: "apps"
            description: Translation.tr("Terminal, volume mixer, network settings and more")
        }
    }
}
