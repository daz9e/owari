pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.modules.common.functions

/**
 * Speech recognition models for voice dictation: what is installed, downloads
 * and removal, through scripts/dictation/models.py. Used by both the shell and
 * the settings app. Downloads are detached processes, so they outlive either one
 * and their state is read back from the models folder.
 */
Singleton {
    id: root

    readonly property var options: Config.options.dictation
    readonly property string script: FileUtils.trimFileProtocol(`${Directories.scriptPath}/dictation/models.py`)
    // Python with onnx-asr (nix: end4.dictation.enable)
    readonly property string python: Quickshell.env("ILLOGICAL_IMPULSE_DICTATION_PYTHON") ?? ""
    readonly property bool available: python.length > 0
    readonly property string dir: options.modelsPath.trim() || Directories.dictationModels
    readonly property string modelId: options.model.trim()
    readonly property string quantization: options.quantization.trim()
    // The user brings their own model folder or recognizer, nothing to download
    readonly property bool managed: available && options.modelPath.trim().length === 0 && options.transcribeCommand.trim().length === 0

    // Catalog models, plus the selected one if it is not in the catalog.
    // Fields: see defaults/dictation/models.json and model_status() in models.py
    property var models: []
    property bool ready: false
    readonly property var current: models.find(m => m.id === modelId) ?? null
    readonly property bool downloading: models.some(m => m.downloading)
    // Keep `models` fresh while something shows it
    property bool watching: false

    // The last download() call from this process
    property real downloadRequestedAt: 0

    signal refreshed

    function isCatalogModel(model) {
        return model.sizeMB !== undefined;
    }

    function refresh() {
        if (statusProc.running)
            statusProc.again = true;
        else
            statusProc.running = true;
    }

    function download(id) {
        if (!root.available || id.length === 0)
            return;
        Quickshell.execDetached([root.python, root.script, "download", "--dir", root.dir, "--quantization", root.quantization, "--id", id]);
        root.downloadRequestedAt = Date.now();
        settleTimer.restart();
    }

    function remove(id) {
        Quickshell.execDetached(["python3", root.script, "remove", "--dir", root.dir, "--id", id]);
        settleTimer.restart();
    }

    onDirChanged: if (ready) refresh()
    onModelIdChanged: if (ready) refresh()
    onQuantizationChanged: if (ready) refresh()

    // A started process needs a moment before its effect shows up in the status
    Timer {
        id: settleTimer
        interval: 5000
    }
    Timer {
        interval: 700
        repeat: true
        running: root.watching || root.downloading || settleTimer.running
        onTriggered: root.refresh()
    }

    Process {
        id: statusProc
        property bool again: false
        command: ["python3", root.script, "status", "--dir", root.dir, "--quantization", root.quantization, "--id", root.modelId]
        stdout: StdioCollector {
            id: statusOutput
        }
        onExited: (exitCode, exitStatus) => {
            if (statusProc.again) {
                statusProc.again = false;
                Qt.callLater(root.refresh);
                return;
            }
            try {
                const text = statusOutput.text;
                // Keep the same objects when nothing changed, so views don't rebuild
                if (text !== root._lastStatus) {
                    root.models = JSON.parse(text);
                    root._lastStatus = text;
                }
                root.ready = true;
            } catch (e) {
                console.warn("[DictationModels] could not read the model status:", e);
                return;
            }
            root.refreshed();
        }
    }
    property string _lastStatus: ""
}
