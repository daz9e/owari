pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick

/**
 * A tiny screen that acts out a window management action.
 */
Rectangle {
    id: root
    required property var scene
    property bool playing: false
    property color accent: Appearance.colors.colPrimary
    property color onAccent: Appearance.colors.colOnPrimary
    property real t: scene.rest

    implicitHeight: 40
    implicitWidth: implicitHeight * 1.55
    radius: 6
    color: scene.bare ? "transparent" : Appearance.colors.colLayer0Base
    border.width: scene.bare ? 0 : 1
    border.color: Appearance.colors.colOutlineVariant

    onPlayingChanged: {
        if (playing) {
            settle.stop();
            if (scene.rest === 1) t = 0;
            loop.restart();
        } else {
            loop.stop();
            settle.restart();
        }
    }

    SequentialAnimation {
        id: loop
        loops: Animation.Infinite
        NumberAnimation { target: root; property: "t"; to: 0; duration: 140 }
        NumberAnimation {
            target: root
            property: "t"
            from: 0
            to: 1
            duration: 520
            easing.type: Easing.InOutCubic
        }
        PauseAnimation { duration: 700 }
        // Fade before rewinding, playing it backwards would look like the opposite action
        NumberAnimation { target: stage; property: "opacity"; to: 0; duration: 130 }
        PropertyAction { target: root; property: "t"; value: 0 }
        NumberAnimation { target: stage; property: "opacity"; to: 1; duration: 130 }
    }

    ParallelAnimation {
        id: settle
        NumberAnimation { target: root; property: "t"; to: root.scene.rest; duration: 200; easing.type: Easing.OutCubic }
        NumberAnimation { target: stage; property: "opacity"; to: 1; duration: 130 }
    }

    Item {
        id: stage
        anchors.fill: parent
        anchors.margins: 2
        clip: true

        Repeater {
            model: root.scene.from.length
            delegate: Rectangle {
                id: miniWindow
                required property int index
                readonly property var a: root.scene.from[index]
                readonly property var b: root.scene.to[index]
                function mix(key) {
                    return a[key] + (b[key] - a[key]) * root.t;
                }
                readonly property real focusAmount: mix("f")

                x: mix("x") * stage.width
                y: mix("y") * stage.height
                width: mix("w") * stage.width
                height: mix("h") * stage.height
                opacity: mix("o")
                radius: 3
                readonly property color tint: ColorUtils.mix(root.accent, Appearance.colors.colOutlineVariant, focusAmount)
                color: a.frame ? "transparent" : tint
                border.width: a.frame ? 1.5 : 0
                border.color: tint

                MaterialSymbol {
                    anchors.centerIn: parent
                    visible: text.length > 0
                    text: miniWindow.a.s
                    color: root.onAccent
                    iconSize: Math.min(miniWindow.width, miniWindow.height) * 0.95
                }
                StyledText {
                    anchors.centerIn: parent
                    visible: text.length > 0
                    text: miniWindow.a.t
                    color: root.onAccent
                    font.pixelSize: Math.min(root.height * 0.46, miniWindow.width * 0.62)
                    font.weight: Font.Bold
                }
            }
        }
    }
}
