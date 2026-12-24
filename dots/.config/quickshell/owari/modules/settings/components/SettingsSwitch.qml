import QtQuick
import qs.modules.common.widgets

SettingsRow {
    id: root
    clickable: true
    onClicked: edit(!value)

    StyledSwitch {
        checked: root.value ?? false
        onToggled: root.edit(checked)
    }
}
