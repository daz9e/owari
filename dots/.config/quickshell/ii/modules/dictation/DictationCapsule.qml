pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Pill shown while dictating: [mic shape] [wavy level line] [elapsed time].
 * Opens as a bubble around the mic, then stretches into a capsule; closing
 * flattens the wave and collapses back into the bubble.
 */
Item {
    id: root

    readonly property alias background: background
    property bool recording: Dictation.recording
    property real level: Dictation.level
    property int elapsedSeconds: Dictation.elapsedSeconds
    property string animation: Dictation.animation
    signal closed
    signal clicked

    // Animation progress values, all 0..1
    property real bubble: 0
    property real expand: 0
    property real reveal: 0

    readonly property real capsuleHeight: 48
    readonly property real iconInset: (capsuleHeight - micShape.implicitSize) / 2
    readonly property real waveWidth: 168
    readonly property real fullWidth: iconInset + micShape.implicitSize + 14 + waveWidth + 14 + timeText.implicitWidth + 18

    implicitWidth: fullWidth
    implicitHeight: capsuleHeight

    function formatTime(total) {
        const m = Math.floor(total / 60);
        const s = total % 60;
        return `${m}:${s < 10 ? "0" : ""}${s}`;
    }

    onRecordingChanged: recording ? open() : close()
    Component.onCompleted: if (recording) open()

    function open() {
        closeAnim.stop();
        openAnim.restart();
    }
    function close() {
        openAnim.stop();
        closeAnim.restart();
    }

    ParallelAnimation {
        id: openAnim
        NumberAnimation {
            target: root; property: "bubble"; to: 1
            duration: Appearance.animationCurves.expressiveFastSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
        }
        SequentialAnimation {
            PauseAnimation { duration: 90 }
            NumberAnimation {
                target: root; property: "expand"; to: 1
                duration: Appearance.animationCurves.expressiveDefaultSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
            }
        }
        SequentialAnimation {
            PauseAnimation { duration: 220 }
            NumberAnimation {
                target: root; property: "reveal"; to: 1
                duration: 450
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
            }
        }
    }

    SequentialAnimation {
        id: closeAnim
        NumberAnimation {
            target: root; property: "reveal"; to: 0
            duration: 220
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.emphasizedAccel
        }
        NumberAnimation {
            target: root; property: "expand"; to: 0
            duration: 300
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.emphasizedAccel
        }
        NumberAnimation {
            target: root; property: "bubble"; to: 0
            duration: 180
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.emphasizedAccel
        }
        ScriptAction { script: root.closed() }
    }

    StyledRectangularShadow {
        target: background
        opacity: root.bubble
    }

    Rectangle {
        id: background
        anchors.centerIn: parent
        height: root.capsuleHeight
        width: root.capsuleHeight + (root.fullWidth - root.capsuleHeight) * Math.max(0, root.expand)
        radius: height / 2
        color: Appearance.colors.colBackgroundSurfaceContainer
        clip: true
        scale: 0.5 + 0.5 * root.bubble
        opacity: Math.min(1, root.bubble * 1.5)

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.clicked()
        }

        MaterialShapeWrappedMaterialSymbol {
            id: micShape
            anchors {
                left: parent.left
                leftMargin: root.iconInset
                verticalCenter: parent.verticalCenter
            }
            text: "mic"
            iconSize: Appearance.font.pixelSize.huge
            shape: root.recording ? MaterialShape.Shape.Cookie7Sided : MaterialShape.Shape.Circle
            color: root.recording ? Appearance.colors.colPrimary : Appearance.colors.colSecondaryContainer
            colSymbol: root.recording ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSecondaryContainer
            scale: 1 + 0.12 * root.level

            Behavior on color {
                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
            }
            Behavior on scale {
                NumberAnimation { duration: 90; easing.type: Easing.OutQuad }
            }
        }

        Loader {
            id: wave
            anchors {
                left: micShape.right
                leftMargin: 14
                verticalCenter: parent.verticalCenter
            }
            width: root.waveWidth
            height: 32
            sourceComponent: switch (root.animation) {
                case "bars": return barsComponent;
                case "shapes": return shapesComponent;
                default: return waveComponent;
            }
        }
        Component {
            id: waveComponent
            DictationWave {
                level: root.level
                active: root.recording
                reveal: root.reveal
            }
        }
        Component {
            id: barsComponent
            DictationBars {
                level: root.level
                active: root.recording
                reveal: root.reveal
            }
        }
        Component {
            id: shapesComponent
            DictationShapes {
                level: root.level
                active: root.recording
                reveal: root.reveal
            }
        }

        StyledText {
            id: timeText
            anchors {
                left: wave.right
                leftMargin: 14
                verticalCenter: parent.verticalCenter
            }
            opacity: root.reveal
            text: root.formatTime(root.elapsedSeconds)
            color: Appearance.colors.colOnSurfaceVariant
            font {
                family: Appearance.font.family.numbers
                variableAxes: Appearance.font.variableAxes.numbers
                pixelSize: Appearance.font.pixelSize.normal
                features: { "tnum": 1 }
            }
        }
    }
}
