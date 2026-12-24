import QtQuick
import QtQuick.Window
import qs.modules.common
import qs.modules.common.widgets

/**
 * Opens another page of the settings window. Named like that page unless told otherwise.
 */
SettingsRow {
    id: root
    required property string page
    readonly property var target: Window.window?.pages?.find(entry => entry.id === page)
    icon: target?.icon ?? ""
    title: target?.name ?? ""
    clickable: true
    onClicked: Window.window.openPage(page)

    MaterialSymbol {
        text: "chevron_right"
        iconSize: Appearance.font.pixelSize.huge
        color: Appearance.colors.colOnLayer1
    }
}
