import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.settings.components
import Quickshell.Io

SettingsPage {
    id: root
    title: Translation.tr("Language")

    Process {
        id: translationProc
        property string locale: ""
        command: [Directories.aiTranslationScriptPath, locale]
    }

    SettingsCard {
        SettingsDropdown {
            key: "language.ui"
            icon: "language"
            title: Translation.tr("Interface language")
            options: [
                { value: "auto", displayName: Translation.tr("Same as the system") },
                ...Translation.allAvailableLanguages.map(code => ({ value: code, displayName: SettingsStore.languageName(code) }))
            ]
        }
    }

    SettingsCard {
        title: Translation.tr("Language missing?")

        SettingsRow {
            icon: "translate"
            title: Translation.tr("Translate with Gemini")
            description: translationProc.running ? Translation.tr("Translating, keep this window open") : Translation.tr("Takes about 2 minutes. Needs a Gemini API key, type /key in the left sidebar to add it")
            stacked: true

            ToolbarTextField {
                id: localeInput
                Layout.fillHeight: false
                Layout.fillWidth: true
                implicitHeight: 38
                leftPadding: 14
                colBackground: Appearance.colors.colLayer3Base
                placeholderText: Translation.tr("Language code, like fr_FR")
            }
            SettingsButton {
                enabled: !translationProc.running && localeInput.text.trim().length > 0
                materialIcon: "translate"
                mainText: Translation.tr("Translate")
                onClicked: {
                    translationProc.locale = localeInput.text.trim();
                    translationProc.running = true;
                }
            }
        }
    }
}
