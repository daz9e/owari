import QtQuick
import qs.modules.common
import qs.modules.common.widgets

RippleButtonWithIcon {
    downAction: () => forceActiveFocus() // Text fields save before the button acts
    implicitHeight: 38
    horizontalPadding: 14
    buttonRadius: Appearance.rounding.full
    colBackground: Appearance.colors.colSecondaryContainer
    colBackgroundHover: Appearance.colors.colSecondaryContainerHover
    colRipple: Appearance.colors.colSecondaryContainerActive
}
