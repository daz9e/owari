pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Usage limits of AI subscriptions, for the tools the user is logged in to.
 */
Singleton {
    id: root

    readonly property string scriptPath: FileUtils.trimFileProtocol(`${Directories.scriptPath}/ai/subscription-usage.py`)
    readonly property bool enabled: Config.ready && Config.options.bar.aiUsage.enable
    readonly property int fetchInterval: Math.max(1, Config.options.bar.aiUsage.fetchInterval) * 60 // seconds

    // [{ id, name, error, windows: [{ kind, label, percent, resetsAt }] }]
    // error: "" | "expired" | "rateLimited" | "unavailable". The windows are from an earlier reading if set.
    property var providers: []
    readonly property bool available: providers.length > 0

    function refresh() {
        fetch(30);
    }

    function fetch(maxAge: int) {
        if (!root.enabled || fetchProc.running) return;
        fetchProc.command = ["python3", root.scriptPath, "--max-age", `${maxAge}`];
        fetchProc.running = true;
    }

    // The fullest window is the one that will get in the way first. -1 when nothing is known
    function highestPercent(provider): real {
        return Math.max(-1, ...provider.windows.map(usageWindow => usageWindow.percent));
    }

    // The given number of providers that are closest to a limit, in their usual order
    function fullestProviders(count: int): var {
        const fullest = [...providers].sort((a, b) => highestPercent(b) - highestPercent(a)).slice(0, count);
        return providers.filter(provider => fullest.includes(provider));
    }

    function iconName(provider): string {
        return ({
            "claude": "claude-symbolic.svg",
            "codex": "openai-symbolic.svg",
            "opencode-go": "opencode-symbolic.svg",
            "copilot": "github-copilot-symbolic.svg",
            "zai": "zai-symbolic.svg",
            "kimi": "kimi-symbolic.svg",
            "antigravity": "google-gemini-symbolic.svg",
        })[provider.id] ?? "spark-symbolic.svg";
    }

    function windowName(usageWindow): string {
        const name = ({
            session: Translation.tr("Session"),
            weekly: Translation.tr("Week"),
            monthly: Translation.tr("Month"),
        })[usageWindow.kind] ?? usageWindow.kind;
        return usageWindow.label ? `${name} • ${usageWindow.label}` : name;
    }

    function errorText(error: string): string {
        switch (error) {
        case "expired": return Translation.tr("Login expired, open its app to renew it");
        case "rateLimited": return Translation.tr("Too many requests, will retry later");
        case "unavailable": return Translation.tr("Could not update");
        default: return "";
        }
    }

    function timeUntilReset(usageWindow): string {
        if (!usageWindow.resetsAt) return "";
        // Reading the clock keeps the text up to date
        const minutes = Math.max(0, Math.ceil((usageWindow.resetsAt * 1000 - DateTime.clock.date.getTime()) / 60000));
        const days = Math.floor(minutes / 1440);
        const hours = Math.floor(minutes / 60) % 24;
        if (days > 0) return Translation.tr("%1d %2h").arg(days).arg(hours);
        if (hours > 0) return Translation.tr("%1h %2m").arg(hours).arg(minutes % 60);
        return Translation.tr("%1m").arg(minutes);
    }

    Timer {
        interval: root.fetchInterval * 1000
        repeat: true
        running: root.enabled
        triggeredOnStart: true
        onTriggered: root.fetch(root.fetchInterval - 30)
    }

    Process {
        id: fetchProc
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim().length === 0) return;
                try {
                    root.providers = JSON.parse(text);
                } catch (e) {
                    console.warn(`[AiUsage] Unreadable output: ${e.message}`);
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0) console.warn(`[AiUsage] ${text.trim()}`);
            }
        }
    }
}
