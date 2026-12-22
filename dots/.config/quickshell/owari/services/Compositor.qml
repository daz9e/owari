pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

/**
 * Compositor integration layer for niri.
 *
 * Keeps a normalized view of niri's IPC state (windows, workspaces, outputs)
 * which the rest of the shell consumes, and exposes niri actions.
 */
Singleton {
    id: root

    readonly property string scratchpadName: "scratchpad"

    property bool available: false
    property bool overviewOpen: false

    // Raw state from niri IPC
    property var rawOutputs: []
    property var rawWorkspaces: []
    property var rawWindows: []
    property var rawLayers: []
    property var keyboardLayouts: ({ names: [], current_idx: 0 })

    // Normalized state used by the shell
    property var monitors: []
    property var workspaces: []
    property var workspaceById: ({})
    property var windows: []
    property var windowByAddress: ({})
    property var addresses: []
    property var activeWorkspace: ({
        id: 1,
        idx: 1,
        name: "",
        output: "",
        monitor: ""
    })
    property var focusedMonitor: null
    property var activeWindow: null
    property var layers: ({})
    property var specialWorkspace: null
    property bool specialWorkspaceActive: false
    property string focusedOutputName: ""
    property int lastRegularWorkspaceIndex: 1
    property var toplevelMap: ({})
    property var toplevelValues: ToplevelManager.toplevels.values

    signal rawEvent(var event)
    signal outputsChanged()
    signal windowFocusChanged(var window)
    signal configReloaded()
    signal keyboardLayoutChanged()

    Component.onCompleted: {
        refreshOutputs();
        refreshFocusedOutput();
        refreshLayers();
    }

    onToplevelValuesChanged: rebuild()

    Connections {
        target: ToplevelManager
        function onActiveToplevelChanged() {
            root.rebuild();
        }
    }

    function emitRaw(name, data) {
        root.rawEvent({
            name: name,
            data: data
        });
    }

    // ------------------------------------------------------------------
    // Niri IPC actions
    // ------------------------------------------------------------------

    function action(args) {
        Quickshell.execDetached(["niri", "msg", "action"].concat(args.map(a => String(a))));
    }

    function focusWorkspace(reference) {
        action(["focus-workspace", reference]);
    }

    function focusWorkspaceNumber(number) {
        // Static workspaces "1".."10" are declared in the niri config.
        action(["focus-workspace", number]);
    }

    function focusWorkspaceUp() {
        action(["focus-workspace-up"]);
    }

    function focusWorkspaceDown() {
        action(["focus-workspace-down"]);
    }

    function focusWorkspacePrevious() {
        action(["focus-workspace-previous"]);
    }

    function focusMonitor(name) {
        action(["focus-monitor", name]);
    }

    function focusWindow(id) {
        if (id === undefined || id === null)
            action(["focus-window"]);
        else
            action(["focus-window", "--id", id]);
    }

    function focusColumnLeft() {
        action(["focus-column-left"]);
    }

    function focusColumnRight() {
        action(["focus-column-right"]);
    }

    function focusWindowUp() {
        action(["focus-window-up"]);
    }

    function focusWindowDown() {
        action(["focus-window-down"]);
    }

    function moveColumnLeft() {
        action(["move-column-left"]);
    }

    function moveColumnRight() {
        action(["move-column-right"]);
    }

    function moveWindowUp() {
        action(["move-window-up"]);
    }

    function moveWindowDown() {
        action(["move-window-down"]);
    }

    function closeWindow(id) {
        if (id === undefined || id === null)
            action(["close-window"]);
        else
            action(["close-window", "--id", id]);
    }

    function moveWindowToWorkspace(windowId, reference, follow) {
        const args = ["move-window-to-workspace"];
        if (windowId !== undefined && windowId !== null)
            args.push("--window-id", windowId);
        args.push("--focus", follow ? "true" : "false");
        args.push(reference);
        action(args);
    }

    function moveWindowToWorkspaceNumber(windowId, number, follow = false) {
        moveWindowToWorkspace(windowId, number, follow);
    }

    function moveWindowToScratchpad(windowId) {
        moveWindowToWorkspace(windowId, scratchpadName, false);
    }

    function toggleScratchpad() {
        if (specialWorkspaceActive)
            focusWorkspacePrevious();
        else
            focusWorkspace(scratchpadName);
    }

    function setColumnWidth(change) {
        action(["set-column-width", change]);
    }

    function toggleWindowFloating() {
        action(["toggle-window-floating"]);
    }

    function maximizeColumn() {
        action(["maximize-column"]);
    }

    function fullscreenWindow() {
        action(["fullscreen-window"]);
    }

    function toggleWindowedFullscreen() {
        action(["toggle-windowed-fullscreen"]);
    }

    function toggleOverview() {
        action(["toggle-overview"]);
    }

    function focusColumn(direction) {
        switch (direction) {
        case "l":
        case "left":
            focusColumnLeft();
            break;
        case "r":
        case "right":
            focusColumnRight();
            break;
        case "u":
        case "up":
            focusWindowUp();
            break;
        case "d":
        case "down":
            focusWindowDown();
            break;
        }
    }

    function moveWindowDirection(direction) {
        switch (direction) {
        case "l":
        case "left":
            moveColumnLeft();
            break;
        case "r":
        case "right":
            moveColumnRight();
            break;
        case "u":
        case "up":
            moveWindowUp();
            break;
        case "d":
        case "down":
            moveWindowDown();
            break;
        }
    }

    function moveWindowOffset(windowId, x, y) {
        // Floating windows: niri sets an absolute position relative to the workspace.
        const window = root.windows.find(w => w.id === windowId);
        if (!window)
            return;
        action([
            "move-floating-window",
            "--id", windowId,
            "--x", Math.round(x),
            "--y", Math.round(y)
        ]);
    }

    function reloadConfig() {
        action(["load-config-file"]);
    }

    function killFocusedWindow() {
        Quickshell.execDetached([
            "bash", "-c",
            "pid=$(niri msg --json focused-window | jq -r '.pid // empty'); if [ -n \"$pid\" ]; then kill -9 \"$pid\"; fi"
        ]);
    }

    function pickColor() {
        Quickshell.execDetached([
            "bash", "-c",
            "niri msg --json pick-color | jq -r '.rgb | \"#\\(.[0]*255|floor)\\(.[1]*255|floor)\\(.[2]*255|floor)\"' | xargs -I{} sh -c 'printf \"%s\" {} | wl-copy'"
        ]);
    }

    // ------------------------------------------------------------------
    // Lookups
    // ------------------------------------------------------------------

    function monitorFor(screen) {
        if (!screen)
            return root.focusedMonitor ?? (root.monitors.length > 0 ? root.monitors[0] : null);
        const name = screen.name;
        return root.monitors.find(m => m.name === name) ?? root.focusedMonitor ?? (root.monitors.length > 0 ? root.monitors[0] : null);
    }

    function monitorByName(name) {
        return root.monitors.find(m => m.name === name) ?? null;
    }

    function biggestWindowForWorkspace(workspaceId) {
        const windowsInWorkspace = root.windows.filter(w => w.workspace.id === workspaceId);
        return windowsInWorkspace.reduce((maxWin, win) => {
            const maxArea = (maxWin?.size?.[0] ?? 0) * (maxWin?.size?.[1] ?? 0);
            const winArea = (win?.size?.[0] ?? 0) * (win?.size?.[1] ?? 0);
            return winArea > maxArea ? win : maxWin;
        }, null);
    }

    function addressForToplevel(toplevel) {
        if (!toplevel)
            return "";
        for (const address in root.toplevelMap) {
            if (root.toplevelMap[address] === toplevel)
                return address;
        }
        return "";
    }

    function toplevelForAddress(address) {
        return root.toplevelMap[address] ?? null;
    }

    function clientForToplevel(toplevel) {
        const address = root.addressForToplevel(toplevel);
        return address ? (root.windowByAddress[address] ?? null) : null;
    }

    function toplevelsForWorkspace(workspaceId) {
        return root.windows
            .filter(w => w.workspace.id === workspaceId)
            .map(w => root.toplevelMap[w.address])
            .filter(t => !!t);
    }

    function workspacesForMonitor(monitorName) {
        return root.workspaces.filter(ws => ws.output === monitorName);
    }

    function activeWorkspaceForOutput(outputName) {
        return root.workspaces.find(ws => ws.output === outputName && ws.active) ?? null;
    }

    // ------------------------------------------------------------------
    // Event stream
    // ------------------------------------------------------------------

    function handleEvent(event) {
        if (!event || typeof event !== "object")
            return;
        root.available = true;

        for (const name in event) {
            const data = event[name];
            switch (name) {
            case "WorkspacesChanged":
                root.rawWorkspaces = data.workspaces ?? [];
                root.emitRaw("workspacev2", data);
                root.rebuild();
                break;
            case "WorkspaceActivated": {
                for (const ws of root.rawWorkspaces) {
                    ws.is_active = ws.id === data.id;
                    if (data.focused)
                        ws.is_focused = ws.id === data.id;
                }
                const ws = root.rawWorkspaces.find(w => w.id === data.id);
                if (data.focused && ws && ws.output)
                    root.focusedOutputName = ws.output;
                root.emitRaw("workspacev2", data);
                root.rebuild();
                break;
            }
            case "WorkspaceActiveWindowChanged": {
                const ws = root.rawWorkspaces.find(w => w.id === data.workspace_id);
                if (ws)
                    ws.active_window_id = data.active_window_id;
                root.rebuild();
                break;
            }
            case "WorkspaceUrgencyChanged": {
                const ws = root.rawWorkspaces.find(w => w.id === data.id);
                if (ws)
                    ws.is_urgent = data.urgent;
                root.rebuild();
                break;
            }
            case "WindowsChanged":
                root.rawWindows = data.windows ?? [];
                root.emitRaw("openwindow", data);
                root.rebuild();
                break;
            case "WindowOpenedOrChanged": {
                const idx = root.rawWindows.findIndex(w => w.id === data.window.id);
                if (idx >= 0)
                    root.rawWindows[idx] = data.window;
                else
                    root.rawWindows = root.rawWindows.concat([data.window]);
                root.emitRaw("openwindow", data);
                root.emitRaw("windowtitlev2", data);
                root.emitRaw("activewindowv2", data);
                root.rebuild();
                break;
            }
            case "WindowClosed":
                root.rawWindows = root.rawWindows.filter(w => w.id !== data.id);
                root.emitRaw("closewindow", data);
                root.rebuild();
                break;
            case "WindowFocusChanged": {
                for (const w of root.rawWindows)
                    w.is_focused = w.id === data.id;
                root.emitRaw("activewindowv2", data);
                root.rebuild();
                const focused = root.windows.find(w => w.id === data.id) ?? null;
                root.windowFocusChanged(focused);
                break;
            }
            case "WindowUrgencyChanged": {
                const w = root.rawWindows.find(w => w.id === data.id);
                if (w)
                    w.is_urgent = data.urgent;
                root.rebuild();
                break;
            }
            case "WindowLayoutsChanged": {
                const changes = data.changes ?? [];
                for (const change of changes) {
                    const id = Array.isArray(change) ? change[0] : change.id;
                    const layout = Array.isArray(change) ? change[1] : change.layout;
                    const w = root.rawWindows.find(w => w.id === id);
                    if (w)
                        w.layout = layout;
                }
                root.rebuildWindowsOnly();
                break;
            }
            case "KeyboardLayoutsChanged":
                root.keyboardLayouts = data.keyboard_layouts ?? {
                    names: [],
                    current_idx: 0
                };
                root.emitRaw("activelayout", data);
                root.keyboardLayoutChanged();
                break;
            case "KeyboardLayoutSwitched": {
                const old = root.keyboardLayouts;
                root.keyboardLayouts = {
                    names: old.names ?? [],
                    current_idx: data.idx ?? 0
                };
                root.emitRaw("activelayout", data);
                root.keyboardLayoutChanged();
                break;
            }
            case "OverviewOpenedOrClosed":
                root.overviewOpen = !!data.is_open;
                root.emitRaw("overview", data);
                break;
            case "ConfigLoaded":
                root.emitRaw("configreloaded", data);
                root.configReloaded();
                break;
            case "ScreenshotCaptured":
                root.emitRaw("screenshot", data);
                break;
            default:
                break;
            }
        }
    }

    Process {
        id: eventStream
        running: true
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser {
            onRead: line => {
                if (!line || !line.trim())
                    return;
                try {
                    root.handleEvent(JSON.parse(line));
                } catch (e) {
                    console.log("[Compositor] Failed to parse event:", line, e);
                }
            }
        }
        onExited: {
            root.available = false;
            reconnectTimer.restart();
        }
    }

    Timer {
        id: reconnectTimer
        interval: 1000
        repeat: false
        onTriggered: eventStream.running = true
    }

    // Outputs are not part of the niri event stream, so refresh them periodically.
    Timer {
        id: outputsTimer
        interval: 4000
        repeat: true
        running: true
        onTriggered: {
            root.refreshOutputs();
            root.refreshFocusedOutput();
        }
    }

    Process {
        id: outputsProc
        command: ["niri", "msg", "--json", "outputs"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text);
                    const list = Array.isArray(parsed) ? parsed : Object.values(parsed);
                    root.rawOutputs = list;
                    root.rebuild();
                } catch (e) {
                    // niri may not be ready yet
                }
            }
        }
    }

    Process {
        id: focusedOutputProc
        command: ["niri", "msg", "--json", "focused-output"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text);
                    const name = Array.isArray(parsed) ? parsed[0]?.name : parsed?.name;
                    if (name && name !== root.focusedOutputName) {
                        root.focusedOutputName = name;
                        root.rebuild();
                    }
                } catch (e) {
                    // ignore
                }
            }
        }
    }

    Process {
        id: layersProc
        command: ["niri", "msg", "--json", "layers"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text);
                    root.rawLayers = Array.isArray(parsed) ? parsed : Object.values(parsed);
                    root.rebuildLayers();
                } catch (e) {
                    // ignore
                }
            }
        }
    }

    function refreshOutputs() {
        if (!outputsProc.running)
            outputsProc.running = true;
    }

    function refreshFocusedOutput() {
        if (!focusedOutputProc.running)
            focusedOutputProc.running = true;
    }

    function refreshLayers() {
        if (!layersProc.running)
            layersProc.running = true;
    }

    // ------------------------------------------------------------------
    // Normalization
    // ------------------------------------------------------------------

    function transformToInt(transform) {
        switch (transform) {
        case "Normal":
            return 0;
        case "90":
            return 1;
        case "180":
            return 2;
        case "270":
            return 3;
        case "Flipped":
            return 4;
        case "Flipped90":
        case "Flipped-90":
            return 5;
        case "Flipped180":
        case "Flipped-180":
            return 6;
        case "Flipped270":
        case "Flipped-270":
            return 7;
        default:
            return 0;
        }
    }

    function rebuildLayers() {
        const result = {};
        for (const layer of root.rawLayers) {
            if (!result[layer.output])
                result[layer.output] = layer;
        }
        root.layers = result;
    }

    function rebuild() {
        // Determine active/focused raw workspaces and remember the last regular one.
        const focusedRaw = root.rawWorkspaces.find(ws => ws.is_focused) ?? null;
        if (focusedRaw && focusedRaw.name !== root.scratchpadName && focusedRaw.idx !== root.lastRegularWorkspaceIndex)
            root.lastRegularWorkspaceIndex = focusedRaw.idx;

        const focusedOutput = root.focusedOutputName || focusedRaw?.output || root.rawOutputs.find(o => o.logical)?.name || "";

        // Build monitors first, since workspaces reference them.
        const monitorList = root.rawOutputs
            .filter(o => !!o.logical)
            .map(o => {
                const active = root.rawWorkspaces.find(ws => ws.output === o.name && ws.is_active);
                return {
                    id: o.name,
                    name: o.name,
                    x: o.logical.x,
                    y: o.logical.y,
                    width: o.logical.width,
                    height: o.logical.height,
                    scale: o.logical.scale ?? 1,
                    transform: transformToInt(o.logical.transform),
                    reserved: [0, 0, 0, 0],
                    focused: o.name === focusedOutput,
                    activeWorkspace: active ? { id: active.idx, idx: active.idx, name: active.name ?? "" } : null,
                    specialWorkspace: null,
                    raw: o
                };
            })
            .sort((a, b) => a.x - b.x || a.y - b.y);

        const monitorForOutput = name => monitorList.find(m => m.name === name) ?? null;

        // Normalize workspaces (excluding the scratchpad workspace from the regular list).
        const regularRaw = root.rawWorkspaces.filter(ws => ws.name !== root.scratchpadName);
        const scratchRaw = root.rawWorkspaces.find(ws => ws.name === root.scratchpadName) ?? null;

        let lastRegular = regularRaw.find(ws => ws.idx === root.lastRegularWorkspaceIndex && (!focusedRaw || ws.output === focusedRaw.output));
        if (!lastRegular && focusedRaw && focusedRaw.name !== root.scratchpadName)
            lastRegular = regularRaw.find(ws => ws.id === focusedRaw.id) ?? null;
        if (!lastRegular)
            lastRegular = regularRaw.find(ws => ws.is_active && ws.output === focusedOutput) ?? regularRaw[0] ?? null;

        const specialActive = !!focusedRaw && focusedRaw.name === root.scratchpadName;

        const workspaceList = regularRaw.map(ws => {
            const monitor = monitorForOutput(ws.output) ?? (monitorList.length > 0 ? monitorList[0] : null);
            return {
                id: ws.idx,
                idx: ws.idx,
                rawId: ws.id,
                name: ws.name ?? "",
                output: ws.output ?? "",
                monitor: monitor,
                active: ws.is_active && !(specialActive && ws.idx === lastRegular?.idx),
                focused: ws.is_focused && ws.name !== root.scratchpadName,
                urgent: ws.is_urgent,
                activeWindowId: ws.active_window_id,
                toplevels: {
                    values: []
                }
            };
        });

        // If the scratchpad is active, the regular workspace indicator should stay on the
        // previously active workspace, matching the old special-workspace behaviour.
        let uiActive = regularRaw.find(ws => ws.is_focused && ws.name !== root.scratchpadName) ?? lastRegular ?? (regularRaw[0] ?? null);
        if (specialActive && lastRegular) {
            uiActive = lastRegular;
            for (const ws of workspaceList) {
                if (ws.idx === lastRegular.idx && ws.output === lastRegular.output)
                    ws.active = true;
            }
        }

        const normalizedFocusedRaw = specialActive ? lastRegular : focusedRaw;
        const activeWs = normalizedFocusedRaw ? workspaceList.find(ws => ws.rawId === normalizedFocusedRaw.id) : null;

        const byId = {};
        for (const ws of workspaceList)
            byId[ws.id] = ws;

        // Normalize windows.
        const windowList = root.rawWindows.map(raw => {
            const rawWs = root.rawWorkspaces.find(ws => ws.id === raw.workspace_id) ?? null;
            const wsIdx = rawWs ? rawWs.idx : 0;
            const normalizedWs = rawWs ? {
                id: rawWs.idx,
                idx: rawWs.idx,
                rawId: rawWs.id,
                name: rawWs.name ?? "",
                output: rawWs.output ?? ""
            } : {
                id: 0,
                idx: 0,
                rawId: 0,
                name: "",
                output: ""
            };
            const output = monitorForOutput(rawWs?.output) ?? null;
            const layout = raw.layout ?? {};
            const tileSize = layout.tile_size ?? [0, 0];
            const windowSize = layout.window_size ?? tileSize;
            const pos = layout.tile_pos_in_workspace_view ?? null;
            const scrollingPos = layout.pos_in_scrolling_layout ?? null;
            let localX = pos ? pos[0] : 0;
            let localY = pos ? pos[1] : 0;
            if (!pos && scrollingPos) {
                // Off-screen columns on inactive workspaces don't have a view position;
                // approximate one so previews/overviews still have something sensible.
                const col = scrollingPos[0] ?? 1;
                const row = scrollingPos[1] ?? 1;
                const avgWidth = Math.max(160, Math.min(tileSize[0] || 400, (output?.width ?? 1280) * 0.5));
                localX = (col - 1) * (avgWidth + 8);
                localY = (row - 1) * ((tileSize[1] ?? 300) + 8);
            }
            localX = Math.max(0, localX);
            localY = Math.max(0, localY);
            const absX = (output?.x ?? 0) + localX;
            const absY = (output?.y ?? 0) + localY;
            const address = "0x" + raw.id.toString(16);
            return {
                id: raw.id,
                address: address,
                title: raw.title ?? "",
                class: raw.app_id ?? "",
                appId: raw.app_id ?? "",
                pid: raw.pid ?? 0,
                workspace: normalizedWs,
                workspaceRawId: raw.workspace_id ?? 0,
                monitor: rawWs?.output ?? "",
                monitorId: rawWs?.output ?? "",
                at: [absX, absY],
                localAt: [localX, localY],
                size: [tileSize[0] ?? 0, tileSize[1] ?? 0],
                tileSize: [tileSize[0] ?? 0, tileSize[1] ?? 0],
                windowSize: [windowSize[0] ?? 0, windowSize[1] ?? 0],
                offsetInTile: layout.window_offset_in_tile ?? [0, 0],
                col: scrollingPos ? scrollingPos[0] : 1,
                row: scrollingPos ? scrollingPos[1] : 1,
                floating: !!raw.is_floating,
                pinned: false,
                fullscreen: false,
                maximized: false,
                xwayland: false,
                focused: !!raw.is_focused,
                urgent: !!raw.is_urgent,
                raw: raw
            };
        });

        // Niri 26.04 only exposes tile_pos_in_workspace_view for floating windows;
        // for tiled windows compute positions from pos_in_scrolling_layout and tile_size.
        const tiledGroups = {};
        for (const win of windowList) {
            const rawPos = win.raw?.layout?.tile_pos_in_workspace_view ?? null;
            if (win.floating) {
                win.localAt = rawPos ? [Math.max(0, rawPos[0]), Math.max(0, rawPos[1])] : [0, 0];
            } else {
                const key = `${win.monitor}:${win.workspace.id}`;
                if (!tiledGroups[key])
                    tiledGroups[key] = [];
                tiledGroups[key].push(win);
            }
        }
        for (const key in tiledGroups) {
            const group = tiledGroups[key];
            const columns = {};
            for (const win of group) {
                if (!columns[win.col])
                    columns[win.col] = [];
                columns[win.col].push(win);
            }
            const colKeys = Object.keys(columns).map(Number).sort((a, b) => a - b);
            let x = 0;
            for (const colKey of colKeys) {
                const tiles = columns[colKey].sort((a, b) => a.row - b.row);
                const colWidth = Math.max(...tiles.map(t => t.size[0] || 0));
                let y = 0;
                for (const t of tiles) {
                    t.localAt = [x, y];
                    y += (t.size[1] || 0) + 4;
                }
                x += colWidth + 4;
            }
        }
        for (const win of windowList) {
            const output = monitorForOutput(win.monitor) ?? null;
            win.at = [(output?.x ?? 0) + win.localAt[0], (output?.y ?? 0) + win.localAt[1]];
        }

        // Map Wayland toplevels to niri windows (used for activation/close/fullscreen and
        // foreign-toplevel based UI).
        const tops = root.toplevelValues ?? [];
        const usedTops = [];
        const topMap = {};
        for (const win of windowList) {
            let candidates = tops.filter(t => usedTops.indexOf(t) === -1 && t.appId === win.class && t.title === win.title);
            if (candidates.length === 0)
                candidates = tops.filter(t => usedTops.indexOf(t) === -1 && t.appId === win.class);
            if (candidates.length === 0)
                continue;
            // Prefer the activated toplevel for the focused window.
            let match = win.focused ? (candidates.find(t => t.activated) ?? candidates[0]) : candidates[0];
            usedTops.push(match);
            topMap[win.address] = match;
            if (match.fullscreen)
                win.fullscreen = true;
            if (match.maximized)
                win.maximized = true;
            win.toplevel = match;
        }

        const byAddress = {};
        for (const win of windowList)
            byAddress[win.address] = win;

        // Active window: niri's focused window (or the active window on the focused workspace).
        let activeWin = windowList.find(w => w.focused) ?? null;

        // Attach toplevels to workspaces for compatibility.
        for (const ws of workspaceList) {
            ws.toplevels = {
                values: windowList.filter(w => w.workspace.id === ws.id).map(w => topMap[w.address]).filter(t => !!t)
            };
        }

        root.monitors = monitorList;
        root.workspaces = workspaceList;
        root.workspaceById = byId;
        root.windows = windowList;
        root.windowByAddress = byAddress;
        root.addresses = windowList.map(w => w.address);
        root.activeWorkspace = activeWs ?? {
            id: uiActive?.idx ?? 1,
            idx: uiActive?.idx ?? 1,
            name: uiActive?.name ?? "",
            output: uiActive?.output ?? "",
            monitor: uiActive?.output ?? ""
        };
        root.specialWorkspace = scratchRaw ? {
            id: scratchRaw.idx,
            idx: scratchRaw.idx,
            rawId: scratchRaw.id,
            name: scratchRaw.name ?? root.scratchpadName,
            output: scratchRaw.output ?? "",
            active: scratchRaw.is_active,
            focused: scratchRaw.is_focused
        } : null;
        root.specialWorkspaceActive = specialActive;
        root.focusedMonitor = monitorList.find(m => m.name === focusedOutput) ?? monitorList[0] ?? null;
        root.activeWindow = activeWin;
        root.toplevelMap = topMap;

        // Update monitor active workspace / special workspace references.
        for (const m of monitorList) {
            const active = workspaceList.find(ws => ws.output === m.name && ws.active) ?? null;
            m.activeWorkspace = active ? {
                id: active.id,
                idx: active.idx,
                name: active.name
            } : null;
            m.specialWorkspace = specialActive && specialRawOutputMatch(scratchRaw, m.name) ? {
                name: root.scratchpadName,
                id: scratchRaw.idx
            } : null;
        }

        root.outputsChanged();
    }

    function specialRawOutputMatch(scratch, outputName) {
        return !!scratch && scratch.output === outputName;
    }

    function rebuildWindowsOnly() {
        // Update window layouts without rebuilding workspace/monitor state.
        const updated = root.rawWindows;
        if (!updated)
            return;
        // Re-running rebuild() is cheap and keeps references consistent.
        root.rebuild();
    }
}
