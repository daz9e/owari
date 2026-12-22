import QtQuick

/**
 * Speech-like fake input level (0..1): syllable bursts with short pauses
 * between phrases. Stand-in until real microphone capture lands; also drives
 * the settings preview.
 */
Item {
    id: root

    property bool running: false
    property real level: 0
    property real _target: 0

    onRunningChanged: if (!running) {
        level = 0;
        _target = 0;
    }

    Timer {
        interval: 90
        repeat: true
        running: root.running
        onTriggered: {
            if (Math.random() < 0.06) {
                root._target = 0.04; // pause between phrases
                interval = 300 + Math.random() * 400;
            } else {
                root._target = 0.25 + Math.random() * 0.75;
                interval = 70 + Math.random() * 110;
            }
        }
    }
    FrameAnimation {
        running: root.running
        onTriggered: {
            const k = 1 - Math.exp(-frameTime * (root._target > root.level ? 18 : 7));
            root.level += (root._target - root.level) * k;
        }
    }
}
