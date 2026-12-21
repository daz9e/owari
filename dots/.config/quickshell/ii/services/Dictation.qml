pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.dictation

/**
 * Voice dictation state.
 * Audio capture and local transcription are not wired yet: `level` is simulated
 * so the capsule animation can be built and tuned. Replace the fake level with
 * the real microphone RMS (0..1) once recording lands.
 */
Singleton {
    id: root

    property bool recording: false
    property real startedAt: 0
    property int elapsedSeconds: 0
    // Smoothed input level, 0..1. Consumers animate from this.
    readonly property real level: fakeLevel.level

    // Capsule animation: "wave" | "bars" | "shapes". `animationOverride` is runtime-only (IPC).
    readonly property list<string> animations: ["wave", "bars", "shapes"]
    property string animationOverride: ""
    readonly property string animation: animationOverride || Config.options.dictation.animation

    function cycleAnimation() {
        const i = root.animations.indexOf(root.animation);
        root.animationOverride = root.animations[(i + 1) % root.animations.length];
    }

    // A choice made in settings wins over a runtime override
    Connections {
        target: Config.options.dictation
        function onAnimationChanged() {
            root.animationOverride = "";
        }
    }

    function start() {
        if (root.recording)
            return;
        root.startedAt = Date.now();
        root.elapsedSeconds = 0;
        root.recording = true;
    }

    function stop() {
        if (!root.recording)
            return;
        root.recording = false;
    }

    function toggle() {
        if (root.recording)
            root.stop();
        else
            root.start();
    }

    Timer {
        interval: 250
        repeat: true
        running: root.recording
        onTriggered: root.elapsedSeconds = Math.floor((Date.now() - root.startedAt) / 1000)
    }

    FakeVoiceLevel {
        id: fakeLevel
        running: root.recording
    }
}
