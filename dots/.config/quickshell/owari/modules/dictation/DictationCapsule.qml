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
    // "idle" | "recording" | "transcribing" | "done"
    property string phase: Dictation.phase
    readonly property bool shown: phase !== "idle"
    readonly property bool recording: phase === "recording"
    readonly property bool transcribing: phase === "transcribing"
    readonly property bool done: phase === "done"
    // What the mic button shows; keeps the last non-idle look while closing
    property string look: "recording"
    onPhaseChanged: if (phase !== "idle") look = phase
    property real level: Dictation.level
    property int elapsedSeconds: Dictation.elapsedSeconds
    property string animation: Dictation.animation
    property bool nearLimit: Dictation.nearLimit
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

    onShownChanged: shown ? open() : close()
    Component.onCompleted: if (shown) open()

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

        MaterialShape {
            id: micShape
            anchors {
                left: parent.left
                leftMargin: root.iconInset
                verticalCenter: parent.verticalCenter
            }
            implicitSize: 34

            // While transcribing the shape morphs through a few forms in place
            readonly property list<var> thinkingShapes: [
                MaterialShape.Shape.SoftBurst,
                MaterialShape.Shape.Cookie9Sided,
                MaterialShape.Shape.Pentagon,
                MaterialShape.Shape.Sunny,
                MaterialShape.Shape.Cookie4Sided,
                MaterialShape.Shape.Clover4Leaf,
            ]
            property int thinkingIndex: 0
            Timer {
                interval: 650
                repeat: true
                running: root.transcribing
                onRunningChanged: if (running) micShape.thinkingIndex = 0
                onTriggered: micShape.thinkingIndex = (micShape.thinkingIndex + 1) % micShape.thinkingShapes.length
            }

            shape: root.look === "transcribing" ? thinkingShapes[thinkingIndex] : root.look === "done" ? MaterialShape.Shape.Circle : MaterialShape.Shape.Cookie7Sided
            color: root.look === "transcribing" ? Appearance.colors.colTertiary : Appearance.colors.colPrimary
            scale: root.recording ? 1 + 0.12 * root.level : 1

            Behavior on color {
                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
            }
            Behavior on scale {
                NumberAnimation { duration: 90; easing.type: Easing.OutQuad }
            }

            MaterialSymbol {
                id: micSymbol
                anchors.centerIn: parent
                iconSize: Appearance.font.pixelSize.huge
                readonly property string targetIcon: root.look === "transcribing" ? "edit_note" : root.look === "done" ? "check" : "mic"
                text: "mic"
                color: root.look === "transcribing" ? Appearance.colors.colOnTertiary : Appearance.colors.colOnPrimary
                Behavior on color {
                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                }
                // Shrink out, swap glyph, pop back in
                onTargetIconChanged: iconSwap.restart()
                SequentialAnimation {
                    id: iconSwap
                    NumberAnimation {
                        target: micSymbol; property: "scale"; to: 0.4
                        duration: 110; easing.type: Easing.InQuad
                    }
                    ScriptAction { script: micSymbol.text = micSymbol.targetIcon }
                    NumberAnimation {
                        target: micSymbol; property: "scale"; to: 1
                        duration: Appearance.animationCurves.expressiveFastSpatialDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
                    }
                }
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
                processing: root.transcribing
                reveal: root.reveal
            }
        }
        Component {
            id: barsComponent
            DictationBars {
                level: root.level
                active: root.recording
                processing: root.transcribing
                reveal: root.reveal
            }
        }
        Component {
            id: shapesComponent
            DictationShapes {
                level: root.level
                active: root.recording
                processing: root.transcribing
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
            property real dim: root.look === "recording" ? 1 : 0.45
            Behavior on dim {
                animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
            }
            opacity: root.reveal * dim
            text: root.formatTime(root.elapsedSeconds)
            color: root.nearLimit ? Appearance.colors.colError : Appearance.colors.colOnSurfaceVariant
            font {
                family: Appearance.font.family.numbers
                variableAxes: Appearance.font.variableAxes.numbers
                pixelSize: Appearance.font.pixelSize.normal
                features: { "tnum": 1 }
            }
        }
    }
}
