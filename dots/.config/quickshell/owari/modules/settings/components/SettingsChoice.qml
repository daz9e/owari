import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Pick one of a few options with short names. For more or longer ones use SettingsDropdown.
 * options: list of { value, displayName }
 */
SettingsRow {
    id: root
    property var options: []
    property var currentValue: value // Override together with onEdited when there is no single key
    stacked: width < 560

    Rectangle {
        implicitWidth: segments.implicitWidth + 8
        implicitHeight: 40
        radius: Appearance.rounding.full
        color: Appearance.colors.colLayer4Base

        Row {
            id: segments
            anchors.centerIn: parent

            Repeater {
                model: root.options
                RippleButton {
                    id: segment
                    required property var modelData
                    toggled: SettingsStore.same(root.currentValue, modelData.value)
                    implicitHeight: 32
                    horizontalPadding: 14
                    buttonRadius: Appearance.rounding.full
                    colBackgroundHover: Appearance.colors.colLayer4Hover
                    colRipple: Appearance.colors.colLayer4Active
                    onClicked: root.edit(modelData.value)
                    contentItem: RowLayout {
                        spacing: 4
                        MaterialSymbol {
                            visible: segment.toggled
                            text: "check"
                            iconSize: Appearance.font.pixelSize.large
                            color: Appearance.colors.colOnPrimary
                        }
                        StyledText {
                            text: segment.modelData.displayName
                            color: segment.toggled ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer4
                        }
                    }
                }
            }
        }
    }
}
