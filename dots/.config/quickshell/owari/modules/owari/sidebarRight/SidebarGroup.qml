import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * A titled group of rows, like the cards of the settings
 */
ColumnLayout {
    id: root
    property string title: ""
    default property alias rows: rowColumn.data

    Layout.fillWidth: true
    Layout.fillHeight: false // Layouts stretch by default
    spacing: 6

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
