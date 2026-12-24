import QtQuick
import qs.modules.common
import qs.modules.common.widgets

/**
 * One of several options shown as pictures. The picture goes inside.
 */
Item {
    id: root
    property string label: ""
    property bool selected: false
    property real pictureHeight: 72
    default property alias picture: pictureArea.data
    signal clicked()

    implicitWidth: 124
    implicitHeight: pictureHeight + 28

    Rectangle {
        id: frame
        width: parent.width
        height: root.pictureHeight
        radius: Appearance.rounding.normal
        color: mouseArea.containsMouse ? Appearance.colors.colLayer4Hover : Appearance.colors.colLayer4Base

        Item {
            id: pictureArea
            anchors.fill: parent
            anchors.margins: 8
        }
        Rectangle { // Above the picture
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            border.width: root.selected ? 3 : 0
            border.color: Appearance.colors.colPrimary
        }
    }
    Row {
        id: labelRow
        anchors {
            top: frame.bottom
            topMargin: 6
            horizontalCenter: parent.horizontalCenter
        }
        spacing: 4

        MaterialSymbol {
            visible: root.selected
            anchors.verticalCenter: parent.verticalCenter
            text: "check_circle"
            fill: 1
            iconSize: Appearance.font.pixelSize.normal
            color: Appearance.colors.colPrimary
        }
        StyledText {
            text: root.label
            font.pixelSize: Appearance.font.pixelSize.smallie
            color: root.selected ? Appearance.colors.colPrimary : Appearance.colors.colOnLayer2
        }
    }
    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
