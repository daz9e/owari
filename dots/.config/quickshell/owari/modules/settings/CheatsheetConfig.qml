import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Shortcut list")

    SettingsCard {
        title: Translation.tr("Keys")

        SettingsRow {
            id: superKeyRow
            key: "cheatsheet.superKey"
            icon: "keyboard_command_key"
            title: Translation.tr("Super key symbol")
            stacked: true

            ConfigSelectionArray {
                Layout.fillWidth: true
                currentValue: superKeyRow.value
                onSelected: newValue => superKeyRow.edit(newValue)
                // Symbols of the Nerd Font
                options: ["󰖳", "", "󰨡", "", "󰌽", "󰣇", "", "", "", "", "", "󱄛", "", "", "", "⌘", "󰀲", "󰟍", ""].map(symbol => ({ value: symbol, displayName: symbol }))
            }
        }
        SettingsSwitch {
            key: "cheatsheet.useMacSymbol"
            icon: "keyboard_option_key"
            title: Translation.tr("Symbols for Ctrl, Alt and Shift")
            description: Translation.tr("Like on a Mac")
        }
        SettingsSwitch {
            key: "cheatsheet.useFnSymbol"
            icon: "function"
            title: Translation.tr("Symbols for F1 to F12")
        }
        SettingsSwitch {
            key: "cheatsheet.useMouseSymbol"
            icon: "mouse"
            title: Translation.tr("Symbols for the mouse")
        }
        SettingsSwitch {
            key: "cheatsheet.splitButtons"
            icon: "keyboard_keys"
            title: Translation.tr("A cap for every key")
            description: Translation.tr("\"Ctrl + A\" instead of \"Ctrl A\"")
        }
    }

    SettingsCard {
        title: Translation.tr("Text size")

        SettingsSlider {
            key: "cheatsheet.fontSize.key"
            icon: "format_size"
            title: Translation.tr("Keys")
            from: 8
            to: 30
            stepSize: 1
            percent: false
            suffix: " px"
        }
        SettingsSlider {
            key: "cheatsheet.fontSize.comment"
            icon: "notes"
            title: Translation.tr("Descriptions")
            from: 8
            to: 30
            stepSize: 1
            percent: false
            suffix: " px"
        }
    }
}
