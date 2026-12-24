import QtQuick
import QtQuick.Layouts

/**
 * Text option
 */
SettingsRow {
    id: root
    property alias placeholderText: field.placeholderText
    property alias validator: field.validator
    property real fieldWidth: 220
    property bool allowEmpty: true

    SettingsField {
        id: field
        Layout.fillWidth: root.stacked
        Layout.preferredWidth: root.fieldWidth
        value: root.value ?? ""
        onCommitted: newText => {
            if (newText.length > 0 || root.allowEmpty) root.edit(newText);
        }
    }
}
