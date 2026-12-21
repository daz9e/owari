pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Provides the niri keybinds to the cheatsheet.
 * Parses the hotkey-overlay-title properties out of ~/.config/niri/config.kdl and the files
 * it includes (binds.kdl, custom.kdl, ...), so user overrides replace the default binds.
 */
Singleton {
    id: root
    property var keybinds: []
    property var keybindCategories: []

    readonly property string scriptPath: Quickshell.shellPath("scripts/niri/keybinds.py")
    readonly property string configPath: FileUtils.trimFileProtocol(`${Directories.config}/niri/config.kdl`)

    function refresh() {
        if (!getKeybinds.running) {
            getKeybinds.running = false;
            getKeybinds.running = true;
        }
    }

    Component.onCompleted: refresh()

    Connections {
        target: Compositor
        function onConfigReloaded() {
            root.refresh();
        }
    }

    Process {
        id: getKeybinds
        command: ["python3", root.scriptPath, root.configPath]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.keybinds = JSON.parse(text);
                    var groups = [];
                    for (var i = 0; i < root.keybinds.length; i++) {
                        var bind = root.keybinds[i].description;
                        var group = bind.substring(0, bind.indexOf(":"));
                        if (!groups.includes(group) && group.length > 0) {
                            groups.push(group);
                        }
                    }
                    root.keybindCategories = groups;
                } catch (e) {
                    console.error("[Keybinds] Error parsing keybinds:", e);
                }
            }
        }
    }
}
