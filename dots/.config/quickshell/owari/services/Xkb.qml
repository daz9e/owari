pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.services

/**
 * Exposes the active niri keyboard layout name and code for indicators.
 */
Singleton {
    id: root
    property list<string> layoutCodes: []
    property var cachedLayoutCodes: ({})
    property string currentLayoutName: ""
    property string currentLayoutCode: ""
    property var baseLayoutFilePath: Quickshell.env("OWARI_XKB_BASE_LST") || "/usr/share/X11/xkb/rules/base.lst"
    property bool needsLayoutRefresh: false
    property bool loadingBaseLayout: false

    function updateFromCompositor() {
        const layouts = Compositor.keyboardLayouts?.names ?? [];
        const idx = Compositor.keyboardLayouts?.current_idx ?? 0;
        root.layoutCodes = layouts;
        root.currentLayoutName = layouts[idx] ?? layouts[0] ?? "";
        root.updateLayoutCode();
    }

    onCurrentLayoutNameChanged: root.updateLayoutCode()

    function updateLayoutCode() {
        if (cachedLayoutCodes.hasOwnProperty(currentLayoutName)) {
            root.currentLayoutCode = cachedLayoutCodes[currentLayoutName];
        } else if (currentLayoutName.length > 0 && baseLayoutExists) {
            if (!loadingBaseLayout) {
                loadingBaseLayout = true;
                getLayoutProc.running = true;
            }
        } else {
            root.currentLayoutCode = root.currentLayoutName;
        }
    }

    property bool baseLayoutExists: true

    Component.onCompleted: updateFromCompositor()

    Connections {
        target: Compositor
        function onKeyboardLayoutChanged() {
            root.updateFromCompositor();
        }
    }

    Process {
        id: checkBaseLayoutProc
        running: true
        command: ["test", "-f", root.baseLayoutFilePath]
        onExited: (exitCode, exitStatus) => {
            root.baseLayoutExists = exitCode === 0;
            if (!root.baseLayoutExists)
                root.currentLayoutCode = root.currentLayoutName;
            else
                root.updateLayoutCode();
        }
    }

    Process {
        id: getLayoutProc
        command: ["cat", root.baseLayoutFilePath]

        stdout: StdioCollector {
            id: layoutCollector

            onStreamFinished: {
                const lines = layoutCollector.text.split("\n");
                const targetDescription = root.currentLayoutName;
                let found = false;
                for (const line of lines) {
                    if (!line.trim() || line.trim().startsWith('!'))
                        continue;

                    const matchLayout = line.match(/^\s*(\S+)\s+(.+)$/);
                    if (matchLayout && matchLayout[2] === targetDescription) {
                        root.cachedLayoutCodes[matchLayout[2]] = matchLayout[1];
                        root.currentLayoutCode = matchLayout[1];
                        found = true;
                        break;
                    }

                    const matchVariant = line.match(/^\s*(\S+)\s+(\S+)\s+(.+)$/);
                    if (matchVariant && matchVariant[3] === targetDescription) {
                        const complexLayout = matchVariant[2] + matchVariant[1];
                        root.cachedLayoutCodes[matchVariant[3]] = complexLayout;
                        root.currentLayoutCode = complexLayout;
                        found = true;
                        break;
                    }
                }
                if (!found)
                    root.currentLayoutCode = root.currentLayoutName;
                root.loadingBaseLayout = false;
            }
        }
    }
}
