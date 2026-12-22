import QtQuick
import qs.modules.common

/**
 * Material 3 Expressive style wavy line that reacts to a 0..1 `level`.
 * Two layered strokes: a primary front wave and a softer tertiary echo moving
 * the other way. Ends are tapered so the line reads like a squiggle in a pill.
 */
Canvas {
    id: root

    property real level: 0
    property bool active: true
    property bool processing: false
    // 0..1, line is drawn outwards from the center
    property real reveal: 1
    property color color: Appearance.colors.colPrimary
    property color echoColor: Appearance.colors.colTertiary
    property real lineWidth: 4
    property real wavelength: 26

    // Animated internals
    property real _phase: 0
    property real _time: 0
    property real _amp: 0
    property real _proc: 0
    property real _sweepStart: 0
    onProcessingChanged: if (processing) _sweepStart = _time

    renderStrategy: Canvas.Cooperative

    FrameAnimation {
        running: root.visible && (root.active || root.processing || root._amp > 0.05)
        onTriggered: {
            const target = root.active ? 0.12 + 0.88 * root.level : root.processing ? 0.55 : 0;
            root._proc += ((root.processing ? 1 : 0) - root._proc) * (1 - Math.exp(-frameTime * 6));
            const k = 1 - Math.exp(-frameTime * (target > root._amp ? 16 : 8));
            root._amp += (target - root._amp) * k;
            root._time += frameTime;
            root._phase += frameTime * (3.2 + 5.5 * root._amp);
            root.requestPaint();
        }
    }
    onRevealChanged: requestPaint()
    onWidthChanged: requestPaint()

    function strokeWave(ctx, amp, phase, wavelength, drift, lw) {
        const w = width;
        const cy = height / 2;
        const half = w / 2;
        const span = half * Math.max(0, Math.min(1, reveal));
        const pad = lw / 2;
        const x0 = Math.max(pad, half - span);
        const x1 = Math.min(w - pad, half + span);
        if (x1 - x0 < 0.5)
            return;

        ctx.lineWidth = lw;
        ctx.beginPath();
        for (let x = x0; x <= x1 + 0.01; x += 1.5) {
            const u = x / w;
            const envelope = Math.pow(Math.sin(Math.PI * u), 1.4);
            const swell = 0.62 + 0.38 * Math.sin(2 * Math.PI * 1.15 * u - root._time * drift);
            // Processing: a single wave packet travelling left to right
            const sweep = ((root._time - root._sweepStart) / 1.4) % 1 * 1.3 - 0.15;
            const packet = Math.exp(-Math.pow((u - sweep) / 0.14, 2)) * envelope;
            const shape = envelope * swell * (1 - root._proc) + packet * root._proc;
            const y = cy + amp * shape * Math.sin(2 * Math.PI * x / wavelength - phase);
            if (x === x0)
                ctx.moveTo(x, y);
            else
                ctx.lineTo(x, y);
        }
        ctx.stroke();
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        ctx.lineCap = "round";
        ctx.lineJoin = "round";

        const maxAmp = height / 2 - lineWidth;
        const amp = Math.max(0, maxAmp * root._amp);

        ctx.strokeStyle = Qt.rgba(echoColor.r, echoColor.g, echoColor.b, 0.45);
        strokeWave(ctx, amp * 0.7, -root._phase * 0.8 + 1.3, wavelength * 1.35, -1.3, lineWidth * 0.75);

        ctx.strokeStyle = root.color;
        strokeWave(ctx, amp, root._phase, wavelength, 1.7, lineWidth);
    }
}
