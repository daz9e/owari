import QtQuick
import Quickshell.Wayland
import qs.services
import qs.modules.common as C

NestableObject {
    id: root

    required property var monitor
    readonly property var liveMonitorData: Compositor.monitorFor({ name: root.monitor?.name }) ?? root.monitor
    readonly property var activeWindow: Compositor.activeWindow
    readonly property int activeWorkspace: monitor?.activeWorkspace?.id ?? 1
    readonly property bool currentWorkspaceNotFake: activeWindow !== null
    readonly property int fakeWorkspace: currentWorkspaceNotFake ? -9999 : activeWorkspace
    // niri workspaces are dynamic: only list the ones that exist, split into pages.
    readonly property int pageSize: Math.max(1, C.Config.options.bar.workspaces.shown)
    readonly property var allWorkspaceIds: Compositor.workspaces
        .filter(ws => !root.monitor?.name || ws.output === root.monitor.name)
        .map(ws => ws.id)
        .sort((a, b) => a - b)
    readonly property int activeIndex: Math.max(0, allWorkspaceIds.indexOf(activeWorkspace))
    readonly property int group: Math.floor(activeIndex / pageSize)
    readonly property int activeIndexInGroup: activeIndex % pageSize
    readonly property var workspaceIds: allWorkspaceIds.slice(group * pageSize, (group + 1) * pageSize)
    readonly property int shownCount: workspaceIds.length
    readonly property string specialWorkspaceName: "special"
    readonly property bool specialWorkspaceActive: Compositor.specialWorkspaceActive
        && (!Compositor.specialWorkspace?.output || !root.monitor?.name || Compositor.specialWorkspace.output === root.monitor.name)

    property list<bool> occupied: []
    property list<var> biggestWindow: occupied.map((_, index) => {
        const wsId = getWorkspaceIdAt(index);
        return root.biggestWindowForWorkspace(wsId);
    })

    function getWorkspaceIdAt(index) {
        return root.workspaceIds[index] ?? -1;
    }

    function biggestWindowForWorkspace(wsId) {
        const monitorName = root.monitor?.name;
        const windowsInWorkspace = Compositor.windows.filter(w =>
            w.workspace.id === wsId && (!monitorName || w.monitor === monitorName)
        );
        return windowsInWorkspace.reduce((maxWin, win) => {
            const maxArea = (maxWin?.size?.[0] ?? 0) * (maxWin?.size?.[1] ?? 0);
            const winArea = (win?.size?.[0] ?? 0) * (win?.size?.[1] ?? 0);
            return winArea > maxArea ? win : maxWin;
        }, null);
    }

    function updateWorkspaceOccupied() {
        const monitorName = root.monitor?.name;
        root.occupied = root.workspaceIds.map(thisWorkspaceId => {
            const ws = Compositor.workspaces.find(w => w.id === thisWorkspaceId && (!monitorName || w.output === monitorName));
            if (!ws)
                return false;
            // niri always keeps an empty workspace at the end, and named ones can be empty too.
            const hasWindow = Compositor.windows.some(w => w.monitor === monitorName && w.workspace.id === thisWorkspaceId);
            return ws.active || hasWindow;
        });
    }

    Component.onCompleted: updateWorkspaceOccupied()

    Connections {
        target: Compositor
        function onWorkspacesChanged() {
            root.updateWorkspaceOccupied();
        }
        function onWindowsChanged() {
            root.updateWorkspaceOccupied();
        }
        function onActiveWorkspaceChanged() {
            root.updateWorkspaceOccupied();
        }
    }

    onWorkspaceIdsChanged: {
        updateWorkspaceOccupied();
    }
}
