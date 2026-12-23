pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Finds monochrome logos for windows and command line programs.
 * They come from Simple Icons, installed in Directories.appIcons. Without it only the bundled logos are found.
 */
Singleton {
    id: root

    readonly property string bundledFolder: `${Directories.assetsPath}/icons`
    // Simple Icons name -> how much of its square the logo fills, from 0 to 1
    property var coverage: ({})
    readonly property real bundledCoverage: 0.36 // About the same for all the logos in assets/icons

    // Window app id or program name, in lowercase -> Simple Icons name
    readonly property var aliases: ({
        "bash": "gnubash",
        "claude-code": "claudecode",
        "code-oss": "vscodium",
        "codium": "vscodium",
        "com.obsproject.studio": "obsstudio",
        "emacs": "gnuemacs",
        "fish": "fishshell",
        "gemini": "googlegemini",
        "lazygit": "git",
        "node": "nodedotjs",
        "nvim": "neovim",
        "org.telegram.desktop": "telegram",
        "psql": "postgresql",
        "python3": "python",
        "soffice": "libreoffice",
        "sqlite3": "sqlite",
        "tig": "git",
        "tor browser": "torbrowser",
        "vesktop": "discord",
        "vi": "vim",
        "vlc": "vlcmediaplayer",
        "zed": "zedindustries",
        "zeditor": "zedindustries",
        "zen": "zenbrowser",
        "zen-beta": "zenbrowser",
    })

    // Same, for the logos in assets/icons
    readonly property var bundledAliases: ({
        "codex": "openai-symbolic",
        "copilot": "github-copilot-symbolic",
        "helium": "helium-symbolic", // The browser. Simple Icons only has the network with the same name
    })

    // Programs that share their name with an unrelated brand
    readonly property var unrelated: ["less", "make", "man", "nano", "scalar"]

    // URL of the logo, or "" if there is none
    function find(name: string): string {
        const lower = (name ?? "").toLowerCase();
        if (lower === "" || root.unrelated.includes(lower)) return "";

        const bundled = root.bundledAliases[lower];
        if (bundled) return `file://${root.bundledFolder}/${bundled}.svg`;

        // "org.mozilla.firefox" -> "firefox"
        const lastPart = lower.split(".").pop();
        const slug = [root.aliases[lower], lower, root.aliases[lastPart], lastPart]
            .map(candidate => (candidate ?? "").replace(/[^a-z0-9]/g, ""))
            .find(candidate => candidate !== "" && root.coverage[candidate] !== undefined);
        return slug ? `file://${Directories.appIcons}/${slug}.svg` : "";
    }

    // Size that makes a logo from find() look as big as the others: solid logos are smaller than thin ones
    function opticalSize(logo: string, size: real): real {
        const coverage = root.coverage[logo.split("/").pop().replace(/\.svg$/, "")] ?? root.bundledCoverage;
        const scale = Math.sqrt(0.42 / Math.max(coverage, 0.01));
        return size * Math.max(0.8, Math.min(1.15, scale));
    }

    // Name of the full color icon from the desktop entry or the icon theme, or "" if there is none
    function findDesktopIcon(name: string): string {
        if (!name) return "";
        const steamIcon = name.replace(/^steam_app_(\d+)$/, "steam_icon_$1");
        if (steamIcon !== name && AppSearch.iconExists(steamIcon)) return steamIcon;
        return AppSearch.iconForCommand(name);
    }

    // Same, for the app id of a window
    function findWindowIcon(appId: string): string {
        if (!appId) return "";
        DesktopEntries.applications.values; // Look again when the entries are loaded
        const icon = DesktopEntries.heuristicLookup(appId)?.icon ?? "";
        return AppSearch.iconExists(icon) ? icon : root.findDesktopIcon(appId);
    }

    FileView {
        path: `${Directories.appIcons}/coverage.json`
        printErrors: false
        onLoaded: root.coverage = JSON.parse(text())
    }
}
