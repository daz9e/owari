import QtQuick
import Quickshell.Io

/**
 * Finds the program running in the foreground of a terminal window.
 * Terminals that keep several windows in one process (kitty -1, foot --server) are not supported:
 * there is no way to tell which of the programs belongs to the window.
 */
NestableObject {
    id: root

    property string appId: ""
    property int pid: 0
    property bool enabled: true

    readonly property bool isTerminal: root.terminals.includes(root.appId.toLowerCase())
    // "" when it is not known, or when it is only a shell waiting for a command
    property string name: ""

    readonly property var terminals: [
        "foot", "footclient", "kitty", "alacritty", "org.wezfurlong.wezterm", "com.mitchellh.ghostty",
        "org.kde.konsole", "org.gnome.console", "org.gnome.ptyxis", "xterm", "uxterm"
    ]
    readonly property var shells: ["sh", "bash", "dash", "zsh", "fish", "nu", "elvish", "xonsh"]
    property string lastSample: ""

    // The window is part of the key because windows can share a process
    readonly property string target: root.enabled && root.isTerminal && root.pid > 0 ? `${root.appId}:${root.pid}` : ""
    onTargetChanged: {
        root.lastSample = root.target ? root.sample() : "";
        root.name = root.lastSample;
    }

    function read(path: string): string {
        file.path = path;
        file.reload();
        return file.text() ?? "";
    }

    function sample(): string {
        const children = root.read(`/proc/${root.pid}/task/${root.pid}/children`).trim().split(/\s+/);
        if (children.length !== 1 || children[0] === "") return "";

        // The command name is in parentheses and can contain anything, so count the fields after it
        const stat = root.read(`/proc/${children[0]}/stat`);
        const foreground = Number(stat.slice(stat.lastIndexOf(")") + 2).split(" ")[5]);
        if (!(foreground > 0)) return "";

        const program = root.read(`/proc/${foreground}/comm`).trim()
            .replace(/^\.(.+)-wrap[a-z]*$/, "$1") // Nix wrappers: .btop-wrapped
            .replace(/:.*$/, ""); // tmux: client
        return root.shells.includes(program) ? "" : program;
    }

    Timer {
        running: root.target !== ""
        interval: 1000
        repeat: true
        onTriggered: {
            // Wait for the second sample, so that short commands don't make the icon flicker
            const current = root.sample();
            if (current === root.lastSample) root.name = current;
            root.lastSample = current;
        }
    }

    FileView {
        id: file
        blockAllReads: true
        printErrors: false
    }
}
