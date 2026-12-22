import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.modules.common
import qs.modules.common.functions

/**
 * Voice dictation capsule. Panel-family independent, loaded from shell.qml.
 * IPC: qs -c owari ipc call dictation toggle|start|stop|cancel
 */
Scope {
    id: root

    property bool shown: false
    readonly property var focusedScreen: Quickshell.screens.find(s => s.name === Compositor.focusedMonitor?.name) ?? Quickshell.screens[0]

    Connections {
        target: Dictation
        function onActiveChanged() {
            if (Dictation.active) {
                capsuleWindow.screen = root.focusedScreen;
                root.shown = true;
            }
        }
    }

    PanelWindow {
        id: capsuleWindow
        visible: root.shown
        color: "transparent"

        WlrLayershell.namespace: "quickshell:dictation"
        WlrLayershell.layer: WlrLayer.Overlay
        // Only while recording: the target window must have focus back before the text is typed
        WlrLayershell.keyboardFocus: Dictation.recording && Config.options.dictation.cancelWithEsc ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusiveZone: 0

        anchors.top: true
        implicitWidth: capsule.implicitWidth + Appearance.sizes.elevationMargin * 2
        implicitHeight: capsule.implicitHeight + Appearance.sizes.elevationMargin * 2

        // Explicit geometry: the capsule background resizes around its center
        readonly property rect capsuleRect: {
            const bg = capsule.background;
            bg.x; bg.y; bg.width; bg.height; bg.scale;
            const p = bg.mapToItem(null, 0, 0);
            const s = bg.scale;
            return Qt.rect(p.x, p.y, bg.width * s, bg.height * s);
        }
        mask: Region {
            x: capsuleWindow.capsuleRect.x
            y: capsuleWindow.capsuleRect.y
            width: capsuleWindow.capsuleRect.width
            height: capsuleWindow.capsuleRect.height
        }
        BackgroundEffect.blurRegion: Region {
            x: capsuleWindow.capsuleRect.x
            y: capsuleWindow.capsuleRect.y
            width: Appearance.backgroundBlur ? capsuleWindow.capsuleRect.width : 0
            height: capsuleWindow.capsuleRect.height
            radius: capsuleWindow.capsuleRect.height / 2
        }

        DictationCapsule {
            id: capsule
            anchors.centerIn: parent
            onClosed: root.shown = false
            onClicked: Dictation.transcribing ? Dictation.cancel() : Dictation.toggle()
            focus: true
            Keys.onEscapePressed: Dictation.cancel()
        }
    }

    // First run: get the selected model in the background
    property bool startupChecked: false
    property bool wasDownloading: false
    property int retriesLeft: 0

    Component.onCompleted: DictationModels.refresh()

    Timer {
        id: retryTimer
        interval: 30000 // The network may not be up yet right after login
        onTriggered: DictationModels.download(DictationModels.modelId)
    }

    Connections {
        target: DictationModels
        function onDownloadRequestedAtChanged() {
            root.wasDownloading = true; // It may fail before we ever see it running
        }
        function onRefreshed() {
            const model = DictationModels.current;
            if (!model || !DictationModels.managed)
                return;
            if (!root.startupChecked) {
                root.startupChecked = true;
                if (Config.options.dictation.autoDownload && !model.installed && !model.downloading) {
                    root.retriesLeft = 3;
                    Dictation.reportMissingModel();
                    return;
                }
            }
            if (Date.now() - DictationModels.downloadRequestedAt < 600)
                return; // Not started yet
            if (model.downloading) {
                root.wasDownloading = true;
            } else if (model.installed) {
                if (root.wasDownloading)
                    Dictation.notify(Translation.tr("The speech recognition model is ready"));
                root.wasDownloading = false;
                retryTimer.stop();
            } else if (root.wasDownloading) {
                root.wasDownloading = false;
                if (model.error.length === 0) // Cancelled
                    return;
                if (root.retriesLeft > 0) {
                    root.retriesLeft--;
                    retryTimer.restart();
                } else {
                    Dictation.notify(Translation.tr("Could not download the speech recognition model: %1").arg(model.error));
                }
            }
        }
    }

    // Push-to-talk: hold to talk, tap to toggle
    property bool startedByKey: false
    property real keyPressedAt: 0
    readonly property int holdMs: 250

    Process {
        running: Config.options.dictation.pushToTalk.enable
        command: ["python3", FileUtils.trimFileProtocol(`${Directories.scriptPath}/dictation/hotkey.py`), `${Config.options.dictation.pushToTalk.keyCode}`]
        stdout: SplitParser {
            onRead: line => {
                if (line === "down") {
                    root.startedByKey = !Dictation.recording;
                    root.keyPressedAt = Date.now();
                    Dictation.toggle();
                } else if (line === "up") {
                    if (root.startedByKey && Date.now() - root.keyPressedAt >= root.holdMs)
                        Dictation.stop();
                    root.startedByKey = false;
                } else if (line === "combo") { // The key was meant as a modifier
                    if (root.startedByKey)
                        Dictation.cancel();
                    root.startedByKey = false;
                } else if (line.startsWith("error ")) {
                    Dictation.notify(Translation.tr("Push-to-talk is unavailable: %1").arg(line.slice(6)));
                }
            }
        }
    }

    IpcHandler {
        target: "dictation"

        function toggle(): void {
            Dictation.toggle();
        }
        function start(): void {
            Dictation.start();
        }
        function stop(): void {
            Dictation.stop();
        }
        function cancel(): void {
            Dictation.cancel();
        }
        function status(): string {
            return JSON.stringify({
                phase: Dictation.phase,
                level: Number(Dictation.level.toFixed(3)),
                elapsed: Dictation.elapsedSeconds,
                lastRecording: Dictation.lastRecording,
                lastDuration: Dictation.lastDuration,
                lastText: Dictation.lastText
            });
        }
        function cycleAnimation(): string {
            Dictation.cycleAnimation();
            return Dictation.animation;
        }
        function setAnimation(name: string): void {
            Dictation.animationOverride = name;
        }
    }
}
