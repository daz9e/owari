import QtQuick
import QtQuick.Layouts

/**
 * List of words, edited as comma-separated text
 */
SettingsRow {
    id: root
    stacked: true

    SettingsField {
        Layout.fillWidth: true
        value: Array.from(root.value ?? []).join(", ")
        onCommitted: newText => root.edit(newText.split(",").map(word => word.trim()).filter(word => word.length > 0))
    }
}
