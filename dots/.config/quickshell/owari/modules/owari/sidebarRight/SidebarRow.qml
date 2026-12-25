import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.modules.common
import qs.modules.common.widgets

/**
 * Icon in a circle, title and subtitle on the left, control on the right.
 * Without a title the control takes the whole row. `below` goes under all of that.
 */
Rectangle {
    id: root
    readonly property bool isSidebarRow: true

    property string icon: ""
    property string image: "" // Shown instead of the icon
    property string title: ""
    property string subtitle: ""
    property bool wrapTitle: false
    property string iconTooltip: "" // What clicking the icon does
    property int tone: 0 // Color of the circle: primary, secondary or tertiary
    property bool on: false
    property bool selected: false
    property bool highlighted: false // Something is going on
    property bool clickable: true
    property bool iconClickable: false
    default property alias control: controlSlot.data
    property alias below: belowSlot.data

    signal clicked()
    signal iconClicked()

    // Rows of a group are separate surfaces, only the corners of the group are fully round
    readonly property var visibleRows: Array.from(parent?.visibleChildren ?? []).filter(item => item.isSidebarRow)
    readonly property real topRadius: visibleRows.every(row => row.y >= y) ? Appearance.rounding.large : Appearance.rounding.unsharpenmore
    readonly property real bottomRadius: visibleRows.every(row => row.y <= y) ? Appearance.rounding.large : Appearance.rounding.unsharpenmore
    readonly property color colText: highlighted ? Appearance.colors.colOnPrimaryContainer : selected ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer2

    Layout.fillWidth: true
    implicitHeight: layout.implicitHeight + 24
    topLeftRadius: topRadius
    topRightRadius: topRadius
    bottomLeftRadius: bottomRadius
    bottomRightRadius: bottomRadius
    color: {
        const hovered = clickable && mouseArea.containsMouse;
        if (highlighted) return hovered ? Appearance.colors.colPrimaryContainerHover : Appearance.colors.colPrimaryContainer;
        if (selected) return hovered ? Appearance.colors.colSecondaryContainerHover : Appearance.colors.colSecondaryContainer;
        return hovered ? Appearance.colors.colLayer2Hover : Appearance.colors.colLayer2;
    }
    Accessible.role: Accessible.Button
    Accessible.name: title

    Behavior on color {
        animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
    }

    MouseArea {
        id: mouseArea
        width: parent.width
        height: belowSlot.implicitHeight > 0 ? layout.y + belowSlot.y : parent.height // Not under `below`
        enabled: root.clickable
        hoverEnabled: true
        cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }

    ColumnLayout {
        id: layout
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: 12
            rightMargin: 14
        }
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            ClippingRectangle {
                implicitWidth: 40
                implicitHeight: 40
                radius: root.image.length > 0 ? Appearance.rounding.verysmall : height / 2
                color: root.on ? (iconArea.containsMouse ? Appearance.colors.colPrimaryHover : Appearance.colors.colPrimary)
                    : root.tone === 0 ? (iconArea.containsMouse ? Appearance.colors.colPrimaryContainerHover : Appearance.colors.colPrimaryContainer)
                    : root.tone === 1 ? (iconArea.containsMouse ? Appearance.colors.colSecondaryContainerHover : Appearance.colors.colSecondaryContainer)
                    : (iconArea.containsMouse ? Appearance.colors.colTertiaryContainerHover : Appearance.colors.colTertiaryContainer)

                MaterialSymbol {
                    anchors.centerIn: parent
                    text: root.icon
                    iconSize: Appearance.font.pixelSize.huge
                    fill: root.on || root.highlighted ? 1 : 0
                    color: root.on ? Appearance.colors.colOnPrimary
                        : root.tone === 0 ? Appearance.colors.colOnPrimaryContainer
                        : root.tone === 1 ? Appearance.colors.colOnSecondaryContainer
                        : Appearance.colors.colOnTertiaryContainer
                }
                StyledImage {
                    anchors.fill: parent
                    visible: root.image.length > 0
                    source: root.image
                    sourceSize.width: 80
                    sourceSize.height: 80
                    fillMode: Image.PreserveAspectCrop
                }
                MouseArea {
                    id: iconArea
                    anchors.fill: parent
                    enabled: root.iconClickable
                    visible: root.iconClickable
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.iconClicked()

                    StyledToolTip {
                        text: root.iconTooltip
                        extraVisibleCondition: false
                        alternativeVisibleCondition: iconArea.containsMouse && root.iconTooltip.length > 0
                    }
                }
            }

            ColumnLayout {
                visible: root.title.length > 0
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: root.title
                    textFormat: Text.PlainText
                    wrapMode: root.wrapTitle ? Text.Wrap : Text.NoWrap
                    elide: root.wrapTitle ? Text.ElideNone : Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: root.colText
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: root.subtitle.length > 0
                    text: root.subtitle
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.smallie
                    color: root.colText
                    opacity: 0.8
                }
            }

            RowLayout {
                id: controlSlot
                visible: children.length > 0
                Layout.fillWidth: root.title.length === 0
                spacing: 6
            }
        }

        ColumnLayout {
            id: belowSlot
            Layout.fillWidth: true
            Layout.topMargin: implicitHeight > 0 ? 10 : 0
            spacing: 8
        }
    }
}
