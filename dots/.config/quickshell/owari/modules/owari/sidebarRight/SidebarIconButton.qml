import QtQuick
import qs.modules.common
import qs.modules.common.widgets

/**
 * Round button with only an icon, so the tooltip is also its accessible name
 */
RippleButton {
    id: root
    property string buttonIcon: ""
    property string tooltip: ""

    implicitWidth: 40
    implicitHeight: 40
    padding: 0
    buttonRadius: toggled ? Appearance.rounding.small : height / 2
    colBackground: Appearance.colors.colLayer3
    colBackgroundHover: Appearance.colors.colLayer3Hover
    colRipple: Appearance.colors.colLayer3Active
    Accessible.name: tooltip

    contentItem: MaterialSymbol {
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: root.buttonIcon
        iconSize: Appearance.font.pixelSize.huge
        fill: root.toggled ? 1 : 0
        color: root.toggled ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer3
    }

    StyledToolTip {
        text: root.tooltip
        extraVisibleCondition: root.tooltip.length > 0
    }
}
