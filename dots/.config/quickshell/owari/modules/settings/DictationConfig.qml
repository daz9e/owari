pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.dictation
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Voice dictation")

    readonly property var options: Config.options.dictation
    readonly property bool usesOwnFolder: options.modelPath.trim().length > 0
    readonly property bool usesCatalog: !usesOwnFolder && catalog.some(m => m.id === DictationModels.modelId)
    readonly property var catalog: DictationModels.models.filter(m => DictationModels.isCatalogModel(m))
    readonly property var current: usesOwnFolder ? null : DictationModels.current
    // Keeps the custom fields open before anything is typed in them
    property bool customOpen: false
    readonly property bool customSelected: customOpen || (DictationModels.ready && !usesCatalog)

    // Checking the models takes a process each time, so only while the page is on the screen
    function updateWatching() {
        DictationModels.watching = visible;
        if (visible) DictationModels.refresh();
    }
    Component.onCompleted: updateWatching()
    onVisibleChanged: updateWatching()

    function describe(model) {
        const size = model.sizeMB >= 1000 ? `${(model.sizeMB / 1000).toFixed(1)} GB` : `${model.sizeMB} MB`;
        const languages = model.languages.length <= 3 ? model.languages.join(", ") : Translation.tr("%1 languages").arg(model.languages.length);
        return `${Translation.tr(model.description)}\n${languages} • ${size}`;
    }

    SettingsCard {
        SettingsSwitch {
            key: "dictation.enable"
            icon: "mic"
            title: Translation.tr("Voice dictation")
            description: Translation.tr("Speech is recognized on this computer, nothing is sent anywhere")
        }
        SettingsRow {
            visible: !DictationModels.available
            icon: "warning"
            title: Translation.tr("Speech recognition is not installed (owari.dictation.enable)")
        }
    }

    SettingsCard {
        visible: Config.options.dictation.enable
        title: Translation.tr("Using it")

        SettingsChoice {
            key: "dictation.output"
            icon: "keyboard"
            title: Translation.tr("Put the text")
            options: [
                { value: "type", displayName: Translation.tr("Into the window") },
                { value: "clipboard", displayName: Translation.tr("Into the clipboard") }
            ]
        }
        SettingsDropdown {
            // Custom models: no way to know, offer the current value and auto
            readonly property var codes: root.usesCatalog ? (root.current?.languages ?? []) : ["en", "ru", "de", "es", "fr", "it", "pt", "pl", "uk", "zh", "ja", "ko"]
            readonly property bool selectable: !root.usesCatalog || (root.current?.languageSelectable ?? false)
            key: "dictation.language"
            icon: "language"
            title: Translation.tr("Language")
            description: selectable ? "" : Translation.tr("This model detects the language itself")
            enabled: selectable
            currentValue: selectable ? value : "auto"
            options: [
                { value: "auto", displayName: Translation.tr("Detect automatically") },
                ...codes.map(code => ({ value: code, displayName: SettingsStore.languageName(code) })).sort((a, b) => a.displayName.localeCompare(b.displayName))
            ]
        }
        SettingsSwitch {
            key: "dictation.pushToTalk.enable"
            icon: "touch_long"
            title: Translation.tr("Push-to-talk")
            description: Translation.tr("Hold the key to talk, tap it to start and stop.\nRemove your compositor's keybind for the same key")
        }
        SettingsDropdown {
            visible: Config.options.dictation.pushToTalk.enable
            key: "dictation.pushToTalk.keyCode"
            icon: "keyboard_alt"
            title: Translation.tr("Push-to-talk key")
            options: [
                { value: 100, displayName: Translation.tr("Right Alt") },
                { value: 97, displayName: Translation.tr("Right Ctrl") },
                { value: 126, displayName: Translation.tr("Right Super") }
            ]
        }
        SettingsSwitch {
            key: "dictation.cancelWithEsc"
            icon: "keyboard_return"
            title: Translation.tr("Cancel with Esc")
            description: Translation.tr("Other windows get no keys while recording")
        }
        SettingsSlider {
            key: "dictation.maxMinutes"
            icon: "timer"
            title: Translation.tr("Longest recording")
            to: 60
            stepSize: 1
            valueText: value === 0 ? Translation.tr("No limit") : Translation.tr("%1 min").arg(value)
        }
        SettingsChoice {
            key: "dictation.animation"
            icon: "graphic_eq"
            title: Translation.tr("Animation")
            options: [
                { value: "bars", displayName: Translation.tr("Bars") },
                { value: "shapes", displayName: Translation.tr("Shapes") },
                { value: "wave", displayName: Translation.tr("Wave") }
            ]
        }
    }

    SettingsCard {
        visible: Config.options.dictation.enable
        title: Translation.tr("Model")

        Repeater {
            model: root.catalog.length
            delegate: SettingsRow {
                id: modelRow
                required property int index
                readonly property var entry: root.catalog[index]
                DictationModelRow {
                    name: modelRow.entry?.name ?? ""
                    details: modelRow.entry ? root.describe(modelRow.entry) : ""
                    model: modelRow.entry ?? null
                    selected: !root.customSelected && modelRow.entry?.id === DictationModels.modelId
                    onSelectRequested: {
                        root.customOpen = false;
                        Config.options.dictation.modelPath = "";
                        Config.options.dictation.model = modelRow.entry.id;
                    }
                }
            }
        }
        SettingsRow {
            DictationModelRow {
                name: Translation.tr("Custom model")
                details: root.usesOwnFolder ? root.options.modelPath : root.usesCatalog ? "" : DictationModels.modelId
                model: root.customSelected && !root.usesCatalog ? root.current : null
                selected: root.customSelected
                onSelectRequested: root.customOpen = true
            }
        }
        SettingsText {
            visible: root.customSelected
            key: "dictation.model"
            allowEmpty: false
            icon: "deployed_code"
            title: Translation.tr("Name or Hugging Face repository")
            stacked: true
        }
        SettingsText {
            visible: root.customSelected
            key: "dictation.modelPath"
            icon: "folder"
            title: Translation.tr("Or a folder with a model")
            stacked: true
        }
        SettingsDropdown {
            visible: root.customSelected
            key: "dictation.quantization"
            icon: "compress"
            title: Translation.tr("Precision")
            options: [
                { value: "int8", displayName: Translation.tr("Small and fast (int8)") },
                { value: "fp16", displayName: Translation.tr("Half (fp16)") },
                { value: "", displayName: Translation.tr("Full") }
            ]
        }
        SettingsText {
            visible: root.customSelected
            key: "dictation.transcribeCommand"
            icon: "terminal"
            title: Translation.tr("Or your own command")
            description: Translation.tr("Gets the path of a WAV file, prints the text")
            stacked: true
        }
    }

    SettingsCard {
        visible: Config.options.dictation.enable
        title: Translation.tr("Files")

        SettingsSwitch {
            key: "dictation.autoDownload"
            icon: "download"
            title: Translation.tr("Download the selected model automatically")
        }
        SettingsText {
            key: "dictation.modelsPath"
            icon: "folder"
            title: Translation.tr("Models folder")
            placeholderText: Directories.dictationModels
            stacked: true

            SettingsButton {
                materialIcon: "folder_open"
                mainText: Translation.tr("Open")
                onClicked: Quickshell.execDetached(["bash", "-c", 'dir="${1/#\\~/$HOME}"; mkdir -p "$dir" && xdg-open "$dir"', "_", DictationModels.dir])
            }
        }
        SettingsSwitch {
            key: "dictation.keepLastRecording"
            icon: "bug_report"
            title: Translation.tr("Keep the last recording")
            description: Translation.tr("To find out why recognition went wrong")
        }
    }
}
