import QtQuick
import qs.services
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("AI assistant")

    SettingsCard {
        SettingsDropdown {
            key: "policies.ai"
            icon: "neurology"
            title: Translation.tr("AI assistant")
            options: [
                { value: 0, displayName: Translation.tr("Off") },
                { value: 1, displayName: Translation.tr("On") },
                { value: 2, displayName: Translation.tr("Local models only") }
            ]
        }
        SettingsChoice {
            key: "ai.tool"
            icon: "build"
            title: Translation.tr("May use")
            options: [
                { value: "functions", displayName: Translation.tr("Shell functions") },
                { value: "search", displayName: Translation.tr("Web search") },
                { value: "none", displayName: Translation.tr("Nothing") }
            ]
        }
        SettingsTextArea {
            key: "ai.systemPrompt"
            icon: "description"
            title: Translation.tr("Instructions")
            description: Translation.tr("What the assistant is told before every chat")
        }
    }
}
