import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * A titled group of settings rows
 */
ColumnLayout {
    id: root
    readonly property bool isSettingsCard: true // Search looks for this
    property string title: ""
    default property alias rows: rowColumn.data

    Layout.fillWidth: true
    spacing: 8

    StyledText {
        visible: root.title.length > 0
        Layout.leftMargin: 18
        text: root.title
        font.pixelSize: Appearance.font.pixelSize.small
        font.weight: Font.Medium
        color: Appearance.colors.colPrimary
    }

    ColumnLayout {
        id: rowColumn
        Layout.fillWidth: true
        spacing: 3
    }
}
