pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.common
import qs.modules.common.widgets

/**
 * A row of Material 3 Expressive shapes in palette colors. Each one swells with
 * the voice on its own rhythm and morphs into the next shape on a syllable.
 * Silence shrinks them back to small dots.
 */
Item {
    id: root

    property real level: 0
    property bool active: true
    property bool processing: false
    property real reveal: 1

    readonly property list<var> shapeCycle: [
        MaterialShape.Shape.Cookie7Sided,
        MaterialShape.Shape.Clover4Leaf,
        MaterialShape.Shape.Sunny,
        MaterialShape.Shape.SoftBurst,
        MaterialShape.Shape.Cookie4Sided,
        MaterialShape.Shape.Pentagon,
        MaterialShape.Shape.Flower,
        MaterialShape.Shape.Gem,
    ]
    readonly property list<color> palette: [
        Appearance.colors.colPrimary,
        Appearance.colors.colTertiary,
        Appearance.colors.colSecondary,
        Appearance.colors.colPrimary,
        Appearance.colors.colTertiary,
    ]
    readonly property int count: palette.length
    readonly property real slot: width / count
    readonly property real minSize: 11
    readonly property real maxSize: Math.min(height * 0.8, slot)
    // Calm tuning: slow follow, gentle per-shape rhythm, rare morphs
    property real attack: 6
    property real release: 3
    property real morphCooldown: 1.6

    property real _dt: 0.016
    property real _time: 0
    FrameAnimation {
        running: root.visible
        onTriggered: {
            root._dt = Math.min(frameTime, 0.05);
            root._time += frameTime;
        }
    }

    Repeater {
        model: root.count

        MaterialShape {
            id: shape
            required property int index

            // Per-shape level: shared voice level shaped by its own oscillator
            property real local: 0
            property int shapeIndex: (index * 3) % root.shapeCycle.length
            property bool peaked: false
            property real lastMorph: -10
            readonly property real appear: Math.max(0, Math.min(1, root.reveal * root.count - index * 0.6))

            shape: root.shapeCycle[shapeIndex]
            color: root.palette[index]
            implicitSize: (root.minSize + (root.maxSize - root.minSize) * local) * appear
            x: root.slot * index + (root.slot - width) / 2
            y: (root.height - height) / 2
            rotation: 5 * Math.sin(root._time * 0.6 + index * 1.7) * local
            animation: NumberAnimation {
                duration: Appearance.animation.elementMove.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
            }

            Connections {
                target: root
                function on_TimeChanged() {
                    const wobble = 0.75 + 0.25 * Math.sin(root._time * (1.8 + shape.index * 0.35) + shape.index * 2.1);
                    // Processing: a swell rolls left to right through the row
                    const roll = Math.pow(Math.max(0, Math.sin(root._time * 3.4 - shape.index * 0.8)), 2);
                    const target = root.active ? root.level * wobble : root.processing ? 0.5 * roll : 0;
                    const k = 1 - Math.exp(-root._dt * (target > shape.local ? root.attack : root.release) * (root.processing ? 2 : 1));
                    shape.local += (target - shape.local) * k;
                    // Morph on the rising edge of a louder stretch, not every syllable
                    const threshold = root.processing ? 0.32 : 0.55;
                    const cooldown = root.processing ? 0.8 : root.morphCooldown;
                    if (!shape.peaked && shape.local > threshold && root._time - shape.lastMorph > cooldown) {
                        shape.peaked = true;
                        shape.lastMorph = root._time;
                        shape.shapeIndex = (shape.shapeIndex + 1) % root.shapeCycle.length;
                    } else if (shape.peaked && shape.local < threshold * 0.55) {
                        shape.peaked = false;
                    }
                }
            }
        }
    }
}
