pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.modules.common.functions
import qs.modules.dictation

/**
 * Voice dictation state machine: idle -> recording -> transcribing -> done -> idle.
 * Recording captures the default microphone to a 16 kHz mono WAV via
 * scripts/dictation/record.py, which also streams the live input level.
 * Transcription runs scripts/dictation/transcribe.py (onnx-asr) with a model
 * managed by DictationModels, or `dictation.transcribeCommand <wav>` if set.
 * The text is then typed into the focused window (wtype) or copied.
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
    readonly property real level: Config.options.dictation.simulateInput ? fakeLevel.level : root.micLevel
    property real micLevel: 0
    property real _rawLevel: 0

    readonly property string recordScript: FileUtils.trimFileProtocol(`${Directories.scriptPath}/dictation/record.py`)
    readonly property string transcribeScript: FileUtils.trimFileProtocol(`${Directories.scriptPath}/dictation/transcribe.py`)
    readonly property string customTranscribeCommand: Config.options.dictation.transcribeCommand.trim()
    readonly property string recordingPath: `${Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"}/quickshell-dictation/recording.wav`
    // Last finished recording, input for transcription
    property string lastRecording: ""
    property real lastDuration: 0
    property string lastText: ""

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

    // Time is almost up, see dictation.maxMinutes
    readonly property int maxSeconds: Config.options.dictation.maxMinutes * 60
    readonly property bool nearLimit: root.recording && root.maxSeconds > 0 && root.maxSeconds - root.elapsedSeconds <= 30

    // Set while re-checking a model that was missing last time we looked
    property bool _startWhenReady: false

    function start() {
        if (root.recording || root.transcribing || recorder.running)
            return;
        if (DictationModels.managed && DictationModels.ready && !DictationModels.current?.installed) {
            root._startWhenReady = true;
            DictationModels.refresh();
            return;
        }
        root.beginRecording();
    }

    Connections {
        target: DictationModels
        function onRefreshed() {
            if (!root._startWhenReady)
                return;
            root._startWhenReady = false;
            if (DictationModels.current?.installed)
                root.start();
            else
                root.reportMissingModel();
        }
    }

    // Say why dictation can't start, and get the model if nobody is on it yet
    function reportMissingModel() {
        const model = DictationModels.current;
        if (model?.downloading) {
            root.notify(model.progress === null ? Translation.tr("The speech recognition model is still downloading")
                : Translation.tr("The speech recognition model is still downloading: %1%").arg(Math.round(model.progress * 100)));
            return;
        }
        const name = model?.name ?? DictationModels.modelId;
        root.notify(Translation.tr("Downloading the speech recognition model: %1").arg(model?.sizeMB ? `${name} (${model.sizeMB} MB)` : name));
        DictationModels.download(DictationModels.modelId);
    }

    function notify(message) {
        Quickshell.execDetached(["notify-send", "-a", "Shell", Translation.tr("Voice dictation"), message]);
    }

    function beginRecording() {
        doneTimer.stop();
        root.startedAt = Date.now();
        root.elapsedSeconds = 0;
        root.micLevel = 0;
        root._rawLevel = 0;
        root.lastRecording = "";
        root.lastText = "";
        recorder.cancelled = false;
        recorder.running = true;
        root.phase = "recording";
    }

    // Stop recording and transcribe what was said
    function stop() {
        if (!root.recording)
            return;
        root.phase = "transcribing";
        recorder.finish();
    }

    // Drop everything without transcribing
    function cancel() {
        root._startWhenReady = false;
        recorder.cancelled = true;
        recorder.finish();
        transcriber.cancelled = true;
        transcriber.running = false;
        doneTimer.stop();
        root.phase = "idle";
        if (!recorder.running) // Otherwise once it has finished writing
            root.discardRecording();
    }

    // Voice should not stay on disk longer than needed
    function discardRecording() {
        if (Config.options.dictation.keepLastRecording)
            return;
        root.lastRecording = "";
        Quickshell.execDetached(["rm", "-f", root.recordingPath]);
    }

    function toggle() {
        if (root.recording)
            root.stop();
        else if (!root.transcribing)
            root.start();
    }

    function transcribe(path) {
        if (root.customTranscribeCommand.length === 0 && !DictationModels.available) {
            root.fail(Translation.tr("Speech recognition is not installed (owari.dictation.enable)"));
            return;
        }
        transcriber.cancelled = false;
        transcriber.audioPath = path;
        transcriber.running = true;
    }

    // Where the last phrase was typed, to keep consecutive phrases apart
    property string lastTypedWindow: ""
    property real lastTypedAt: 0
    readonly property int continueWindowMs: 120000

    function deliver(text) {
        root.lastText = text;
        if (Config.options.dictation.output === "clipboard") {
            Quickshell.execDetached(["wl-copy", "--", text]);
            return;
        }
        // The field contents are invisible to us: assume a phrase dictated into
        // the same window shortly after the previous one continues it.
        const windowId = Compositor.activeWindow?.address ?? "";
        const continues = windowId.length > 0 && windowId === root.lastTypedWindow
            && Date.now() - root.lastTypedAt < root.continueWindowMs;
        const typed = continues ? ` ${text}` : text;
        root.lastTypedWindow = windowId;
        root.lastTypedAt = Date.now();
        // Type into the focused window; keep a copy in the clipboard if typing fails
        Quickshell.execDetached(["bash", "-c", 'printf %s "$1" | wtype - || printf %s "$1" | wl-copy', "_", typed]);
    }

    function finishTranscription() {
        if (!root.transcribing)
            return;
        root.phase = "done";
        doneTimer.restart();
    }

    function fail(message) {
        recorder.cancelled = true;
        recorder.finish();
        transcriber.cancelled = true;
        transcriber.running = false;
        root.phase = "idle";
        if (!recorder.running)
            root.discardRecording();
        root.notify(message);
    }

    Process {
        id: recorder
        property bool cancelled: false
        property bool saved: false

        command: ["python3", root.recordScript, root.recordingPath]
        onRunningChanged: if (running) saved = false

        function finish() {
            if (recorder.running)
                recorder.signal(15); // SIGTERM: record.py finalizes the WAV
        }

        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("level ")) {
                    root._rawLevel = parseFloat(line.slice(6)) || 0;
                } else if (line.startsWith("saved ")) {
                    const parts = line.split(" ");
                    recorder.saved = true;
                    root.lastDuration = parseFloat(parts[parts.length - 1]) || 0;
                    root.lastRecording = parts.slice(1, -1).join(" ");
                } else if (line.startsWith("error ")) {
                    console.warn("[Dictation]", line);
                }
            }
        }

        onExited: (exitCode, exitStatus) => {
            root._rawLevel = 0;
            if (recorder.cancelled) {
                root.discardRecording();
                return;
            }
            if (root.recording) {
                // Died on its own while we were still listening
                root.fail(Translation.tr("Microphone recording stopped unexpectedly"));
            } else if (root.transcribing) {
                if (recorder.saved && root.lastDuration > 0.3)
                    root.transcribe(root.lastRecording);
                else
                    root.fail(Translation.tr("Nothing was recorded"));
            }
        }
    }

    // Same attack/release feel as the simulated level: fast up, slower down
    FrameAnimation {
        running: root.recording || root.micLevel > 0.001
        onTriggered: {
            const target = root.recording ? root._rawLevel : 0;
            const k = 1 - Math.exp(-frameTime * (target > root.micLevel ? 18 : 7));
            root.micLevel += (target - root.micLevel) * k;
        }
    }

    Timer {
        interval: 250
        repeat: true
        running: root.recording
        onTriggered: {
            root.elapsedSeconds = Math.floor((Date.now() - root.startedAt) / 1000);
            if (root.maxSeconds > 0 && root.elapsedSeconds >= root.maxSeconds)
                root.stop();
        }
    }

    Process {
        id: transcriber
        property bool cancelled: false
        property string audioPath: ""

        command: root.customTranscribeCommand.length > 0
            ? ["bash", "-c", `${root.customTranscribeCommand} "$1"`, "_", audioPath]
            : [
                DictationModels.python, root.transcribeScript,
                "--models-dir", DictationModels.dir,
                "--model", DictationModels.modelId,
                "--model-path", Config.options.dictation.modelPath.trim(),
                "--quantization", DictationModels.quantization,
                "--language", Config.options.dictation.language,
                audioPath
            ]
        stdout: StdioCollector {
            id: transcriberOutput
        }
        stderr: StdioCollector {
            id: transcriberErrors
        }
        onExited: (exitCode, exitStatus) => {
            if (transcriber.cancelled || !root.transcribing)
                return;
            if (exitCode === 3 && root.customTranscribeCommand.length === 0) {
                // Removed since the last check
                root.cancel();
                root.reportMissingModel();
                return;
            }
            if (exitCode === 5 && root.customTranscribeCommand.length === 0) {
                root.fail(Translation.tr("Could not load the speech recognition model: %1").arg(transcriberErrors.text.trim().split("\n").pop()));
                return;
            }
            if (exitCode !== 0) {
                console.warn("[Dictation] transcription failed:", transcriberErrors.text);
                root.fail(Translation.tr("Transcription failed"));
                return;
            }
            const text = transcriberOutput.text.trim().replace(/\s+/g, " ");
            if (text.length === 0) {
                root.fail(Translation.tr("No speech recognized"));
                return;
            }
            root.deliver(text);
            root.discardRecording();
            root.finishTranscription();
        }
    }

    // Keep the "done" check visible for a moment before the capsule closes
    Timer {
        id: doneTimer
        interval: 750
        onTriggered: if (root.phase === "done") root.phase = "idle"
    }

    FakeVoiceLevel {
        id: fakeLevel
        running: root.recording && Config.options.dictation.simulateInput
    }
}
