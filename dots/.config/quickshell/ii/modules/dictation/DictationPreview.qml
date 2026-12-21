import QtQuick

/**
 * Live, self-contained dictation capsule for settings: fake voice level and a
 * looping timer, independent of the shell's real dictation state.
 */
DictationCapsule {
    id: root

    property real startedAt: Date.now()

    recording: true
    level: fakeLevel.level
    elapsedSeconds: 0
    // Replay the open animation so switching styles feels alive
    onAnimationChanged: {
        startedAt = Date.now();
        elapsedSeconds = 0;
        reveal = 0;
        open();
    }

    FakeVoiceLevel {
        id: fakeLevel
        running: root.visible
    }
    Timer {
        interval: 250
        repeat: true
        running: root.visible
        onTriggered: root.elapsedSeconds = Math.floor((Date.now() - root.startedAt) / 1000) % 60
    }
}
