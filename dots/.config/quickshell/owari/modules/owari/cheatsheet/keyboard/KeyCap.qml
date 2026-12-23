pragma ComponentBehavior: Bound

import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import "keyActions.js" as KeyActions

/**
 * One key of the cheatsheet keyboard. Raised if it does something with the held modifiers.
 */
Item {
    id: root
    required property var keyData
    property var bind: null
    property string label: keyData.label
    property bool held: false // Modifier that is currently on
    property real unit: 80
    property int entryDelay: 0
    property real heightFactor: 1
    readonly property bool isMod: keyData.mod > 0
    readonly property bool hovered: hover.hovered
    readonly property bool active: bind !== null || isMod
    signal modToggled()

    implicitWidth: unit * keyData.w
    implicitHeight: unit * heightFactor

    HoverHandler {
        id: hover
        cursorShape: root.isMod ? Qt.PointingHandCursor : Qt.ArrowCursor
    }
    TapHandler {
        enabled: root.isMod
        onTapped: root.modToggled()
    }

    // Skirt: the side of the keycap, seen from above
    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        visible: root.active
        radius: face.radius
        color: root.held ? Appearance.colors.colPrimaryActive : Appearance.colors.colLayer0Border
    }

    Rectangle {
        id: face
        readonly property bool pressed: root.held || (root.bind !== null && root.hovered)
        anchors {
            fill: parent
            margins: 3
            topMargin: pressed || !root.active ? 5 : 3
            bottomMargin: pressed || !root.active ? 4 : 7
            Behavior on topMargin { NumberAnimation { duration: 90 } }
            Behavior on bottomMargin { NumberAnimation { duration: 90 } }
        }
        radius: Appearance.rounding.small
        color: root.held ? Appearance.colors.colPrimary
            : !root.active ? "transparent"
            : root.hovered ? Appearance.colors.colLayer3Hover : Appearance.colors.colLayer3
        border.width: root.active ? 0 : 1
        border.color: Appearance.colors.colLayer0Border
        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        StyledText {
            id: legend
            anchors {
                left: parent.left
                top: parent.top
                leftMargin: 7
                topMargin: 3
            }
            text: root.label
            font.pixelSize: Math.round(root.unit * 0.155)
            font.weight: root.active ? Font.DemiBold : Font.Normal
            color: root.held ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer1
            opacity: root.active ? 1 : 0.4
        }

        Loader {
            id: content
            anchors.centerIn: parent
            anchors.verticalCenterOffset: root.unit * 0.09
            active: root.bind !== null
            sourceComponent: KeyGlyph {
                visual: KeyActions.resolve(root.bind, AppSearch.iconForCommand(root.bind.app))
                destructive: KeyActions.isDestructive(root.bind)
                playing: root.hovered
                size: Math.round(root.unit * (root.heightFactor < 1 ? 0.3 : 0.42))
            }
        }

        MaterialSymbol {
            anchors {
                right: parent.right
                top: parent.top
                rightMargin: 5
                topMargin: 4
            }
            text: content.item?.visual.badge ?? ""
            visible: text.length > 0
            opacity: content.opacity
            iconSize: Math.round(root.unit * 0.19)
            color: content.item?.destructive ? Appearance.colors.colError : Appearance.colors.colPrimary
        }
    }

    onBindChanged: enter.restart()
    SequentialAnimation {
        id: enter
        PropertyAction { target: content; property: "opacity"; value: 0 }
        PropertyAction { target: content; property: "scale"; value: 0.6 }
        PauseAnimation { duration: root.entryDelay }
        ParallelAnimation {
            NumberAnimation { target: content; property: "opacity"; to: 1; duration: 150 }
            NumberAnimation { target: content; property: "scale"; to: 1; duration: 320; easing.type: Easing.OutBack }
        }
    }
}
