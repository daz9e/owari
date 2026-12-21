import QtQuick
import qs.modules.common

/**
 * Recorder-style level history: rounded bars scroll right to left, the newest
 * sample enters on the right. Silence leaves a trail of dots.
 */
Canvas {
    id: root

    property real level: 0
    property bool active: true
    property real reveal: 1
    property color color: Appearance.colors.colPrimary
    property color tailColor: Appearance.colors.colOnSurfaceVariant
    property real barWidth: 4
    property real gap: 3.5
    property real secondsPerBar: 0.07

    readonly property real step: barWidth + gap
    readonly property int count: Math.ceil(width / step) + 1

    property var _samples: []
    property real _offset: 0
    property real _amp: 0

    renderStrategy: Canvas.Cooperative

    function ensureSamples() {
        while (_samples.length < count)
            _samples.unshift(0);
        while (_samples.length > count)
            _samples.shift();
    }
    onCountChanged: ensureSamples()
    onRevealChanged: requestPaint()

    FrameAnimation {
        running: root.visible && (root.active || root._amp > 0.02)
        onTriggered: {
            root.ensureSamples();
            const target = root.active ? 1 : 0;
            root._amp += (target - root._amp) * (1 - Math.exp(-frameTime * 10));
            root._offset += frameTime / root.secondsPerBar * root.step;
            while (root._offset >= root.step) {
                root._offset -= root.step;
                root._samples.shift();
                const jitter = 0.65 + 0.35 * Math.random();
                root._samples.push(root.active ? Math.min(1, root.level * jitter) : 0);
            }
            root.requestPaint();
        }
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        ctx.lineCap = "round";
        ctx.lineWidth = barWidth;

        const n = _samples.length;
        const cy = height / 2;
        const maxLen = height - barWidth;
        const leftEdge = width * (1 - Math.max(0, Math.min(1, reveal)));
        const fadeWidth = width * 0.35;

        for (let i = 0; i < n; i++) {
            // Newest sample (last) sits at the right edge and slides left
            const x = width - barWidth / 2 - (n - 1 - i) * step - _offset + step;
            if (x < barWidth / 2 || x > width - barWidth / 2 + 0.01 || x < leftEdge)
                continue;
            const len = maxLen * _samples[i] * _amp;
            const t = Math.min(1, x / fadeWidth);
            const c = t < 1 ? Qt.tint(tailColor, Qt.rgba(color.r, color.g, color.b, t)) : color;
            ctx.strokeStyle = Qt.rgba(c.r, c.g, c.b, 0.25 + 0.75 * t);
            ctx.beginPath();
            ctx.moveTo(x, cy - len / 2);
            ctx.lineTo(x, cy + len / 2 + 0.01);
            ctx.stroke();
        }
    }
}
