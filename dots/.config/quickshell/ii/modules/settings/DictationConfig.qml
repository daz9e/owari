pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.dictation

ContentSection {
    id: root
    icon: "mic"
    title: Translation.tr("Voice dictation")

    readonly property var options: Config.options.dictation
    readonly property bool usesOwnFolder: options.modelPath.trim().length > 0
    readonly property bool usesCatalog: !usesOwnFolder && catalog.some(m => m.id === DictationModels.modelId)
    readonly property var catalog: DictationModels.models.filter(m => DictationModels.isCatalogModel(m))
    readonly property var current: usesOwnFolder ? null : DictationModels.current
    // Keeps the custom fields open before anything is typed in them
    property bool customOpen: false
    readonly property bool customSelected: customOpen || (DictationModels.ready && !usesCatalog)

    Component.onCompleted: {
        DictationModels.watching = true;
        DictationModels.refresh();
    }
    Component.onDestruction: DictationModels.watching = false

    function languageName(code) {
        const locale = Qt.locale(code);
        // Unknown codes fall back to the C locale
        const name = locale.name === "C" ? "" : locale.nativeLanguageName;
        return name.length > 0 ? `${name.charAt(0).toUpperCase()}${name.slice(1)} (${code})` : code;
    }

    function describe(model) {
        const size = model.sizeMB >= 1000 ? `${(model.sizeMB / 1000).toFixed(1)} GB` : `${model.sizeMB} MB`;
        const languages = model.languages.length <= 3 ? model.languages.join(", ") : Translation.tr("%1 languages").arg(model.languages.length);
        return `${Translation.tr(model.description)}\n${languages} • ${size}`;
    }

    ConfigSwitch {
        text: Translation.tr("Enable")
        checked: Config.options.dictation.enable
        onCheckedChanged: {
            Config.options.dictation.enable = checked;
        }
    }

    ContentSubsection {
        title: Translation.tr("Model")
        tooltip: Translation.tr("Speech is recognized on this computer, nothing is sent anywhere")

        NoticeBox {
            Layout.fillWidth: true
            visible: !DictationModels.available
            text: Translation.tr("Speech recognition is not installed (end4.dictation.enable)")
        }

        Repeater {
            model: root.catalog.length
            delegate: DictationModelRow {
                required property int index
                readonly property var entry: root.catalog[index]
                name: entry?.name ?? ""
                details: entry ? root.describe(entry) : ""
                model: entry ?? null
                selected: !root.customSelected && entry?.id === DictationModels.modelId
                onSelectRequested: {
                    root.customOpen = false;
                    Config.options.dictation.modelPath = "";
                    Config.options.dictation.model = entry.id;
                }
            }
        }

        DictationModelRow {
            name: Translation.tr("Custom model")
            details: root.usesOwnFolder ? root.options.modelPath : root.usesCatalog ? "" : DictationModels.modelId
            model: root.customSelected && !root.usesCatalog ? root.current : null
            selected: root.customSelected
            onSelectRequested: root.customOpen = true
        }
        MaterialTextField {
            Layout.fillWidth: true
            visible: root.customSelected
            placeholderText: Translation.tr("Name or Hugging Face repository")
            text: root.usesCatalog ? "" : root.options.model
            onEditingFinished: {
                if (text.trim().length > 0)
                    Config.options.dictation.model = text.trim();
            }
        }
        MaterialTextField {
            Layout.fillWidth: true
            visible: root.customSelected
            placeholderText: Translation.tr("Or a folder with a model")
            text: root.options.modelPath
            onEditingFinished: Config.options.dictation.modelPath = text.trim()
        }
    }

    ContentSubsection {
        title: Translation.tr("Language")

        StyledComboBox {
            id: languageSelector
            // Custom models: no way to know, offer the current value and auto
            readonly property var codes: root.usesCatalog ? (root.current?.languages ?? []) : ["en", "ru", "de", "es", "fr", "it", "pt", "pl", "uk", "zh", "ja", "ko"]
            visible: !root.usesCatalog || (root.current?.languageSelectable ?? false)
            buttonIcon: "language"
            textRole: "displayName"
            model: [
                {
                    displayName: Translation.tr("Detect automatically"),
                    value: "auto"
                },
                ...codes.map(code => ({
                    displayName: root.languageName(code),
                    value: code
                })).sort((a, b) => a.displayName.localeCompare(b.displayName))
            ]
            currentIndex: Math.max(0, model.findIndex(item => item.value === root.options.language))
            onActivated: index => {
                Config.options.dictation.language = model[index].value;
            }
        }
        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            visible: !languageSelector.visible
            text: Translation.tr("This model detects the language itself: %1").arg((root.current?.languages ?? []).join(", "))
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
            wrapMode: Text.Wrap
        }
    }

    ContentSubsection {
        title: Translation.tr("Output")

        ConfigSelectionArray {
            currentValue: Config.options.dictation.output
            onSelected: newValue => {
                Config.options.dictation.output = newValue;
            }
            options: [
                {
                    displayName: Translation.tr("Type into the window"),
                    icon: "keyboard",
                    value: "type"
                },
                {
                    displayName: Translation.tr("Copy to clipboard"),
                    icon: "content_copy",
                    value: "clipboard"
                },
            ]
        }
    }

    ContentSubsection {
        title: Translation.tr("Recording")

        ConfigSwitch {
            buttonIcon: "keyboard_return"
            text: Translation.tr("Cancel with Esc")
            checked: Config.options.dictation.cancelWithEsc
            onCheckedChanged: {
                Config.options.dictation.cancelWithEsc = checked;
            }
            StyledToolTip {
                text: Translation.tr("Keyboard input goes to the capsule while recording")
            }
        }
        ConfigSwitch {
            buttonIcon: "touch_long"
            text: Translation.tr("Push-to-talk")
            checked: Config.options.dictation.pushToTalk.enable
            onCheckedChanged: {
                Config.options.dictation.pushToTalk.enable = checked;
            }
            StyledToolTip {
                text: Translation.tr("Hold the key to talk, tap it to start and stop.\nRemove your compositor's keybind for the same key")
            }
        }
        ConfigSelectionArray {
            visible: Config.options.dictation.pushToTalk.enable
            currentValue: Config.options.dictation.pushToTalk.keyCode
            onSelected: newValue => {
                Config.options.dictation.pushToTalk.keyCode = newValue;
            }
            options: [
                {
                    displayName: Translation.tr("Right Alt"),
                    value: 100
                },
                {
                    displayName: Translation.tr("Right Ctrl"),
                    value: 97
                },
                {
                    displayName: Translation.tr("Right Super"),
                    value: 126
                },
            ]
        }
        ConfigSpinBox {
            icon: "timer"
            text: Translation.tr("Time limit (minutes, 0 for none)")
            value: Config.options.dictation.maxMinutes
            from: 0
            to: 60
            stepSize: 1
            onValueChanged: {
                Config.options.dictation.maxMinutes = value;
            }
        }
    }

    ContentSubsection {
        title: Translation.tr("Models folder")

        ConfigSwitch {
            buttonIcon: "download"
            text: Translation.tr("Download the selected model automatically")
            checked: Config.options.dictation.autoDownload
            onCheckedChanged: {
                Config.options.dictation.autoDownload = checked;
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            MaterialTextField {
                Layout.fillWidth: true
                placeholderText: Directories.dictationModels
                text: root.options.modelsPath
                onEditingFinished: Config.options.dictation.modelsPath = text.trim()
            }
            RippleButtonWithIcon {
                materialIcon: "folder_open"
                mainText: Translation.tr("Open folder")
                onClicked: Quickshell.execDetached(["bash", "-c", 'dir="${1/#\\~/$HOME}"; mkdir -p "$dir" && xdg-open "$dir"', "_", DictationModels.dir])
            }
        }
    }

    ContentSubsection {
        title: Translation.tr("Animation")

        ConfigSelectionArray {
            currentValue: Config.options.dictation.animation
            onSelected: newValue => {
                Config.options.dictation.animation = newValue;
            }
            options: [
                {
                    displayName: Translation.tr("Bars"),
                    icon: "graphic_eq",
                    value: "bars"
                },
                {
                    displayName: Translation.tr("Shapes"),
                    icon: "interests",
                    value: "shapes"
                },
                {
                    displayName: Translation.tr("Wave"),
                    icon: "airwave",
                    value: "wave"
                },
            ]
        }

        DictationPreview {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 6
            Layout.bottomMargin: 6
            animation: Config.options.dictation.animation
        }

        RippleButtonWithIcon {
            Layout.alignment: Qt.AlignHCenter
            buttonRadius: Appearance.rounding.full
            materialIcon: "play_arrow"
            mainText: Translation.tr("Try on screen")
            onClicked: Quickshell.execDetached(["qs", "-c", "ii", "ipc", "call", "dictation", "toggle"])
        }
    }
}
