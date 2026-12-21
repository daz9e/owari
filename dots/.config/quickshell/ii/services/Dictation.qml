pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.dictation

/**
 * Voice dictation state machine: idle -> recording -> transcribing -> done -> idle.
 * Audio capture and local transcription are not wired yet: `level` is simulated
 * and transcription is a fake delay, so the capsule can be built and tuned.
 */
Singleton {
    id: root

    // "idle" | "recording" | "transcribing" | "done"
    property string phase: "idle"
    readonly property bool recording: phase === "recording"
    readonly property bool transcribing: phase === "transcribing"
    readonly property bool active: phase !== "idle"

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
        if (root.recording || root.transcribing)
            return;
        doneTimer.stop();
        root.startedAt = Date.now();
        root.elapsedSeconds = 0;
        root.phase = "recording";
    }

    // Stop recording and transcribe what was said
    function stop() {
        if (!root.recording)
            return;
        root.phase = "transcribing";
        fakeTranscription.interval = 1500 + Math.random() * 1500;
        fakeTranscription.restart();
    }

    // Drop everything without transcribing
    function cancel() {
        fakeTranscription.stop();
        doneTimer.stop();
        root.phase = "idle";
    }

    function toggle() {
        if (root.recording)
            root.stop();
        else if (!root.transcribing)
            root.start();
    }

    function finishTranscription() {
        if (!root.transcribing)
            return;
        root.phase = "done";
        doneTimer.restart();
    }

    Timer {
        interval: 250
        repeat: true
        running: root.recording
        onTriggered: root.elapsedSeconds = Math.floor((Date.now() - root.startedAt) / 1000)
    }

    Timer {
        id: fakeTranscription
        onTriggered: root.finishTranscription()
    }

    // Keep the "done" check visible for a moment before the capsule closes
    Timer {
        id: doneTimer
        interval: 750
        onTriggered: if (root.phase === "done") root.phase = "idle"
    }

    FakeVoiceLevel {
        id: fakeLevel
        running: root.recording
    }
}
