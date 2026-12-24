import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets

/**
 * Pick one of many options from a menu.
 * options: list of { value, displayName, icon? }
 */
SettingsRow {
    id: root
    property var options: []
    property real fieldWidth: 220
    property var currentValue: value // Override to show another value than the stored one

    StyledComboBox {
        // A value typed into the config file by hand is offered as it is
        readonly property bool known: root.options.some(option => SettingsStore.same(option.value, root.currentValue))
        Layout.fillWidth: false
        Layout.preferredWidth: root.fieldWidth
        textRole: "displayName"
        model: known ? root.options : [...root.options, { value: root.currentValue, displayName: String(root.currentValue) }]
        currentIndex: model.findIndex(option => SettingsStore.same(option.value, root.currentValue))
        onActivated: index => root.edit(model[index].value)
    }
}
