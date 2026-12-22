import QtQuick

/**
 * Live, self-contained dictation capsule for settings. Loops through the whole
 * flow (recording -> transcribing -> done) with a fake voice level,
 * independent of the shell's real dictation state.
 */
DictationCapsule {
    id: root

    readonly property var durations: ({
        "recording": 4200,
        "transcribing": 2600,
        "done": 900
    })
    readonly property var next: ({
        "recording": "transcribing",
        "transcribing": "done",
        "done": "recording"
    })
    property real startedAt: Date.now()

    phase: "recording"
    level: fakeLevel.level
    elapsedSeconds: 0
    nearLimit: false

    function restartLoop() {
        phase = "recording";
        startedAt = Date.now();
        elapsedSeconds = 0;
        phaseTimer.interval = durations.recording;
        phaseTimer.restart();
    }

    // Replay the reveal so switching styles feels alive
    onAnimationChanged: {
        reveal = 0;
        open();
        restartLoop();
    }

    Timer {
        id: phaseTimer
        interval: root.durations.recording
        running: root.visible
        onTriggered: {
            root.phase = root.next[root.phase];
            if (root.phase === "recording") {
                root.startedAt = Date.now();
                root.elapsedSeconds = 0;
            }
            interval = root.durations[root.phase];
            restart();
        }
    }

    FakeVoiceLevel {
        id: fakeLevel
        running: root.visible && root.phase === "recording"
    }
    Timer {
        interval: 250
        repeat: true
        running: root.visible && root.phase === "recording"
        onTriggered: root.elapsedSeconds = Math.floor((Date.now() - root.startedAt) / 1000)
    }
}
